const router = require('express').Router();
const Anthropic = require('@anthropic-ai/sdk');
const auth = require('../middleware/auth');
const { db, getUserFarmIds } = require('../db');
const { ToolError, TOOL_DEFS, WRITE_TOOL_NAMES, READ_HANDLERS, WRITE_HANDLERS, previewFor } = require('../services/assistantTools');

const MODEL = 'claude-sonnet-5';
const MAX_TOKENS = 1024;
const MAX_TOOL_ROUNDTRIPS = 6; // guard against runaway read-tool loops

const anthropic = new Anthropic();

function sendEvent(res, event, data) {
  res.write(`event: ${event}\ndata: ${JSON.stringify(data)}\n\n`);
}

function loadConversationMessages(conversationId) {
  return db
    .prepare('SELECT role, content FROM assistant_messages WHERE conversation_id = ? ORDER BY id ASC')
    .all(conversationId)
    .map((row) => ({ role: row.role, content: JSON.parse(row.content) }));
}

function saveMessage(conversationId, role, content) {
  db.prepare('INSERT INTO assistant_messages (conversation_id, role, content) VALUES (?, ?, ?)').run(
    conversationId,
    role,
    JSON.stringify(content)
  );
}

function systemPrompt(farm) {
  const today = new Date().toISOString().slice(0, 10);
  return `You are the KukuTrack farm assistant, helping the owner/workers of a poultry farm management app.
Today's date is ${today}. The current farm context is "${farm.name}" (farm id ${farm.id}), but the user may have other farms — use the farmId parameter on tools when relevant, and ask if it's genuinely ambiguous which flock or farm they mean.
Use the read tools freely to answer questions with real data rather than guessing. Never claim an action was taken until a write tool has actually been confirmed and executed — write tools require the user's explicit confirmation, which happens outside your control, so just call the tool and let the system handle confirmation.
Keep responses concise and use the farm's own terminology (flocks/batches, mortality, feed logs, etc.).`;
}

async function runTurn(res, conversation, farmIds, depth = 0) {
  const messages = loadConversationMessages(conversation.id);
  const farm = db.prepare('SELECT id, name FROM farms WHERE id = ?').get(conversation.farm_id);

  const stream = anthropic.messages.stream({
    model: MODEL,
    max_tokens: MAX_TOKENS,
    system: systemPrompt(farm),
    messages,
    tools: TOOL_DEFS,
  });

  stream.on('text', (delta) => sendEvent(res, 'text', { delta }));

  let finalMessage;
  try {
    finalMessage = await stream.finalMessage();
  } catch (err) {
    sendEvent(res, 'error', { message: err.message || 'The assistant failed to respond.' });
    res.end();
    return;
  }

  saveMessage(conversation.id, 'assistant', finalMessage.content);

  if (finalMessage.stop_reason !== 'tool_use') {
    sendEvent(res, 'done', {});
    res.end();
    return;
  }

  const toolUseBlocks = finalMessage.content.filter((b) => b.type === 'tool_use');
  const firstWrite = toolUseBlocks.find((b) => WRITE_TOOL_NAMES.has(b.name));

  if (firstWrite) {
    let preview;
    try {
      preview = previewFor(firstWrite.name, firstWrite.input, farmIds);
    } catch (err) {
      preview = err instanceof ToolError ? err.message : `Run ${firstWrite.name}?`;
    }
    const result = db
      .prepare('INSERT INTO assistant_pending_actions (conversation_id, tool_use_id, tool_name, tool_input, preview) VALUES (?, ?, ?, ?, ?)')
      .run(conversation.id, firstWrite.id, firstWrite.name, JSON.stringify(firstWrite.input), preview);
    sendEvent(res, 'pending_action', {
      actionId: result.lastInsertRowid,
      toolName: firstWrite.name,
      input: firstWrite.input,
      preview,
    });
    res.end();
    return;
  }

  // All tool calls in this turn are reads — execute them and continue the loop.
  const resultBlocks = [];
  for (const block of toolUseBlocks) {
    const handler = READ_HANDLERS[block.name];
    try {
      if (!handler) throw new ToolError(`Unknown tool: ${block.name}`);
      const data = handler(farmIds, block.input || {});
      resultBlocks.push({ type: 'tool_result', tool_use_id: block.id, content: JSON.stringify(data) });
    } catch (err) {
      const message = err instanceof ToolError ? err.message : 'That tool call failed.';
      resultBlocks.push({ type: 'tool_result', tool_use_id: block.id, content: message, is_error: true });
    }
  }
  saveMessage(conversation.id, 'user', resultBlocks);

  if (depth + 1 >= MAX_TOOL_ROUNDTRIPS) {
    sendEvent(res, 'error', { message: 'Stopped after too many tool calls in a row.' });
    res.end();
    return;
  }

  await runTurn(res, conversation, farmIds, depth + 1);
}

function startSSE(res) {
  res.setHeader('Content-Type', 'text/event-stream');
  res.setHeader('Cache-Control', 'no-cache');
  res.setHeader('Connection', 'keep-alive');
  res.flushHeaders();
}

function loadConversationForUser(conversationId, userId, farmIds) {
  const conversation = db.prepare('SELECT * FROM assistant_conversations WHERE id = ?').get(conversationId);
  if (!conversation || conversation.user_id !== userId || !farmIds.includes(conversation.farm_id)) return null;
  return conversation;
}

router.get('/conversations', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    if (!farmIds.length) return res.json({ conversations: [] });
    const rows = db
      .prepare(
        `SELECT id, farm_id AS farmId, title, created_at AS createdAt, updated_at AS updatedAt
         FROM assistant_conversations WHERE user_id = ? AND farm_id IN (${farmIds.join(',')}) ORDER BY updated_at DESC`
      )
      .all(req.user.id);
    res.json({ conversations: rows });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/conversations/:id/messages', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    const conversation = loadConversationForUser(req.params.id, req.user.id, farmIds);
    if (!conversation) return res.status(404).json({ error: 'Conversation not found' });
    const messages = loadConversationMessages(conversation.id);
    const pendingAction = db
      .prepare("SELECT id, tool_name AS toolName, tool_input AS input, preview FROM assistant_pending_actions WHERE conversation_id = ? AND status = 'pending' ORDER BY id DESC LIMIT 1")
      .get(conversation.id);
    res.json({
      conversation: { id: conversation.id, title: conversation.title },
      messages,
      pendingAction: pendingAction ? { ...pendingAction, input: JSON.parse(pendingAction.input) } : null,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/chat', auth, async (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    const { conversationId, farmId, message } = req.body;
    if (!message || !message.trim()) return res.status(400).json({ error: 'message is required' });

    let conversation;
    if (conversationId) {
      conversation = loadConversationForUser(conversationId, req.user.id, farmIds);
      if (!conversation) return res.status(404).json({ error: 'Conversation not found' });
    } else {
      const fid = Number(farmId);
      if (!farmIds.includes(fid)) return res.status(400).json({ error: 'farmId is required and must be a farm you have access to' });
      const result = db
        .prepare('INSERT INTO assistant_conversations (farm_id, user_id, title) VALUES (?, ?, ?)')
        .run(fid, req.user.id, message.trim().slice(0, 60));
      conversation = db.prepare('SELECT * FROM assistant_conversations WHERE id = ?').get(result.lastInsertRowid);
    }

    saveMessage(conversation.id, 'user', [{ type: 'text', text: message.trim() }]);
    db.prepare("UPDATE assistant_conversations SET updated_at = datetime('now') WHERE id = ?").run(conversation.id);

    startSSE(res);
    sendEvent(res, 'conversation', { conversationId: conversation.id });
    await runTurn(res, conversation, farmIds);
  } catch (err) {
    if (res.headersSent) {
      sendEvent(res, 'error', { message: err.message });
      res.end();
    } else {
      res.status(500).json({ error: err.message });
    }
  }
});

async function handleAction(req, res, { execute }) {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    const action = db.prepare('SELECT * FROM assistant_pending_actions WHERE id = ?').get(req.params.id);
    if (!action) return res.status(404).json({ error: 'Action not found' });
    const conversation = loadConversationForUser(action.conversation_id, req.user.id, farmIds);
    if (!conversation) return res.status(404).json({ error: 'Action not found' });
    if (action.status !== 'pending') return res.status(409).json({ error: `This action was already ${action.status}.` });

    const input = JSON.parse(action.tool_input);
    let resultBlock;
    if (execute) {
      try {
        const data = WRITE_HANDLERS[action.tool_name](farmIds, input);
        db.prepare("UPDATE assistant_pending_actions SET status = 'confirmed' WHERE id = ?").run(action.id);
        resultBlock = { type: 'tool_result', tool_use_id: action.tool_use_id, content: JSON.stringify(data) };
      } catch (err) {
        db.prepare("UPDATE assistant_pending_actions SET status = 'failed' WHERE id = ?").run(action.id);
        const message = err instanceof ToolError ? err.message : 'That action failed to execute.';
        resultBlock = { type: 'tool_result', tool_use_id: action.tool_use_id, content: message, is_error: true };
      }
    } else {
      db.prepare("UPDATE assistant_pending_actions SET status = 'cancelled' WHERE id = ?").run(action.id);
      resultBlock = { type: 'tool_result', tool_use_id: action.tool_use_id, content: 'The user declined to confirm this action.', is_error: true };
    }

    saveMessage(conversation.id, 'user', [resultBlock]);
    startSSE(res);
    await runTurn(res, conversation, farmIds);
  } catch (err) {
    if (res.headersSent) {
      sendEvent(res, 'error', { message: err.message });
      res.end();
    } else {
      res.status(500).json({ error: err.message });
    }
  }
}

router.post('/actions/:id/confirm', auth, (req, res) => handleAction(req, res, { execute: true }));
router.post('/actions/:id/cancel', auth, (req, res) => handleAction(req, res, { execute: false }));

module.exports = router;
