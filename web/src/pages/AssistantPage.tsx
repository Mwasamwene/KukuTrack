import { useEffect, useRef, useState } from 'react';
import { Send, Sparkles } from 'lucide-react';
import { api, streamPost } from '../api/client';
import { useFilterOptions } from '../hooks/useFilterOptions';
import PageHeader from '../components/PageHeader';
import { EmptyState } from '../components/ui';
import './assistant.css';

interface DisplayMessage {
  id: string;
  role: 'user' | 'assistant';
  text: string;
}

interface PendingAction {
  actionId: number;
  toolName: string;
  preview: string;
}

interface RawMessage {
  role: string;
  content: { type: string; text?: string }[];
}

function extractText(content: { type: string; text?: string }[]): string {
  return content
    .filter((b) => b.type === 'text')
    .map((b) => b.text ?? '')
    .join('');
}

function toDisplayMessages(raw: RawMessage[]): DisplayMessage[] {
  const out: DisplayMessage[] = [];
  raw.forEach((m, i) => {
    const text = extractText(m.content);
    if (!text) return; // skip tool_use/tool_result-only turns — internal plumbing, not conversation
    out.push({ id: `h-${i}`, role: m.role === 'assistant' ? 'assistant' : 'user', text });
  });
  return out;
}

export default function AssistantPage() {
  const { farms } = useFilterOptions();
  const [farmId, setFarmId] = useState<number | null>(null);
  const [conversationId, setConversationId] = useState<number | null>(null);
  const [messages, setMessages] = useState<DisplayMessage[]>([]);
  const [streamingText, setStreamingText] = useState('');
  const [pendingAction, setPendingAction] = useState<PendingAction | null>(null);
  const [input, setInput] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const streamingRef = useRef('');
  const scrollRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (farmId === null && farms.length > 0) setFarmId(farms[0].id);
  }, [farms, farmId]);

  useEffect(() => {
    if (farmId === null) return;
    let cancelled = false;
    setMessages([]);
    setConversationId(null);
    setPendingAction(null);
    setError(null);
    streamingRef.current = '';
    setStreamingText('');

    (async () => {
      const { conversations } = await api.get<{ conversations: { id: number; farmId: number }[] }>('/assistant/conversations');
      const mostRecent = conversations.find((c) => c.farmId === farmId);
      if (!mostRecent || cancelled) return;
      const detail = await api.get<{
        conversation: { id: number };
        messages: RawMessage[];
        pendingAction: { id: number; toolName: string; preview: string } | null;
      }>(`/assistant/conversations/${mostRecent.id}/messages`);
      if (cancelled) return;
      setConversationId(detail.conversation.id);
      setMessages(toDisplayMessages(detail.messages));
      if (detail.pendingAction) {
        setPendingAction({ actionId: detail.pendingAction.id, toolName: detail.pendingAction.toolName, preview: detail.pendingAction.preview });
      }
    })().catch(() => {});

    return () => {
      cancelled = true;
    };
  }, [farmId]);

  useEffect(() => {
    scrollRef.current?.scrollTo({ top: scrollRef.current.scrollHeight, behavior: 'smooth' });
  }, [messages, streamingText, pendingAction]);

  function finalizeStreaming() {
    if (streamingRef.current) {
      setMessages((prev) => [...prev, { id: `a-${Date.now()}-${Math.random()}`, role: 'assistant', text: streamingRef.current }]);
    }
    streamingRef.current = '';
    setStreamingText('');
  }

  function handleEvent(event: string, data: any) {
    if (event === 'conversation') {
      setConversationId(data.conversationId);
    } else if (event === 'text') {
      streamingRef.current += data.delta;
      setStreamingText(streamingRef.current);
    } else if (event === 'pending_action') {
      finalizeStreaming();
      setPendingAction({ actionId: data.actionId, toolName: data.toolName, preview: data.preview });
      setBusy(false);
    } else if (event === 'done') {
      finalizeStreaming();
      setBusy(false);
    } else if (event === 'error') {
      finalizeStreaming();
      setError(data.message);
      setBusy(false);
    }
  }

  async function send() {
    const text = input.trim();
    if (!text || busy || farmId === null) return;
    setInput('');
    setError(null);
    setMessages((prev) => [...prev, { id: `u-${Date.now()}`, role: 'user', text }]);
    setBusy(true);
    await streamPost('/assistant/chat', { conversationId, farmId, message: text }, handleEvent);
  }

  async function respondToAction(confirm: boolean) {
    if (!pendingAction) return;
    const id = pendingAction.actionId;
    setPendingAction(null);
    setError(null);
    setBusy(true);
    await streamPost(`/assistant/actions/${id}/${confirm ? 'confirm' : 'cancel'}`, {}, handleEvent);
  }

  function startNewConversation() {
    setConversationId(null);
    setMessages([]);
    setPendingAction(null);
    setError(null);
  }

  return (
    <>
      <PageHeader title="Assistant" />
      <div className="main-content assistant-page">
        <div className="assistant-toolbar">
          <select
            className="assistant-farm-select"
            value={farmId ?? ''}
            onChange={(e) => setFarmId(Number(e.target.value))}
          >
            {farms.map((f) => (
              <option key={f.id} value={f.id}>
                {f.name}
              </option>
            ))}
          </select>
          <button type="button" className="btn btn-ghost" onClick={startNewConversation}>
            New conversation
          </button>
        </div>

        <div className="assistant-panel">
          <div className="assistant-messages" ref={scrollRef}>
            {messages.length === 0 && !streamingText && !busy && (
              <EmptyState
                headline="Ask about your farm"
                message='Try "how many birds do I have?" or "log 3 mortalities for B-001 today".'
              />
            )}
            {messages.map((m) => (
              <div key={m.id} className={`assistant-bubble assistant-bubble--${m.role}`}>
                {m.text}
              </div>
            ))}
            {streamingText && <div className="assistant-bubble assistant-bubble--assistant">{streamingText}</div>}
            {busy && !streamingText && (
              <div className="assistant-bubble assistant-bubble--assistant assistant-bubble--thinking">
                <Sparkles size={14} strokeWidth={2} /> Checking your data…
              </div>
            )}
            {pendingAction && (
              <div className="assistant-pending-action">
                <p>{pendingAction.preview}</p>
                <div className="assistant-pending-action-buttons">
                  <button type="button" className="btn btn-primary" onClick={() => respondToAction(true)}>
                    Confirm
                  </button>
                  <button type="button" className="btn btn-ghost" onClick={() => respondToAction(false)}>
                    Cancel
                  </button>
                </div>
              </div>
            )}
            {error && <div className="assistant-error">{error}</div>}
          </div>

          <form
            className="assistant-input-row"
            onSubmit={(e) => {
              e.preventDefault();
              send();
            }}
          >
            <input
              type="text"
              value={input}
              onChange={(e) => setInput(e.target.value)}
              placeholder={pendingAction ? 'Confirm or cancel the action above first…' : 'Ask about your farm…'}
              disabled={busy || !!pendingAction || farmId === null}
            />
            <button type="submit" className="btn btn-primary" disabled={busy || !!pendingAction || !input.trim()}>
              <Send size={16} strokeWidth={2} />
            </button>
          </form>
        </div>
      </div>
    </>
  );
}
