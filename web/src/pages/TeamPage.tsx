import { useEffect, useMemo, useState, type FormEvent } from 'react';
import { KeyRound, Trash2, UserPlus } from 'lucide-react';
import { api, ApiError } from '../api/client';
import type { TeamMember } from '../api/types';
import { useAuth } from '../context/AuthContext';
import { useApiData } from '../hooks/useApiData';
import { useFilterOptions } from '../hooks/useFilterOptions';
import { Badge, Card, EmptyState, ErrorState, LoadingState, Modal } from '../components/ui';
import PageHeader from '../components/PageHeader';

const ROLE_VARIANT: Record<TeamMember['role'], 'green' | 'amber' | 'default'> = {
  owner: 'green',
  manager: 'amber',
  worker: 'default',
};

const EMPTY_FORM = { name: '', email: '', password: '', phone: '', role: 'worker' as 'worker' | 'manager' };

function ResetPasswordModal({
  member,
  farmId,
  onClose,
}: {
  member: TeamMember;
  farmId: number;
  onClose: () => void;
}) {
  const [newPassword, setNewPassword] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState(false);
  const [submitting, setSubmitting] = useState(false);

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    setError(null);
    if (newPassword.length < 6) {
      setError('Password must be at least 6 characters');
      return;
    }
    setSubmitting(true);
    try {
      await api.post(`/team/${member.id}/reset-password`, { farmId, newPassword });
      setSuccess(true);
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Could not reset password');
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <Modal title={`Reset password — ${member.name}`} onClose={onClose}>
      {success ? (
        <p style={{ fontSize: 14 }}>Password reset. Share the new password with {member.name} directly.</p>
      ) : (
        <form onSubmit={handleSubmit} style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
          <p style={{ fontSize: 12, color: 'var(--on-surface-faint)', margin: 0 }}>
            Set a new password for {member.name} ({member.email}). They won't need to know their old one.
          </p>
          <div className="filter-field">
            <label htmlFor="reset-new-password">New password</label>
            <input
              id="reset-new-password"
              type="password"
              required
              value={newPassword}
              onChange={(e) => setNewPassword(e.target.value)}
            />
          </div>
          {error && <p style={{ fontSize: 12, color: 'var(--error-ink)', margin: 0 }}>{error}</p>}
          <button type="submit" className="btn btn-primary" disabled={submitting}>
            {submitting ? 'Resetting…' : 'Reset password'}
          </button>
        </form>
      )}
    </Modal>
  );
}

export default function TeamPage() {
  const { user } = useAuth();
  const { farms, loading: farmsLoading } = useFilterOptions();
  const ownedFarms = useMemo(() => farms.filter((f) => f.ownerId === user?.id), [farms, user]);

  const [farmId, setFarmId] = useState<number | null>(null);
  useEffect(() => {
    if (!farmId && ownedFarms.length > 0) setFarmId(ownedFarms[0].id);
  }, [ownedFarms, farmId]);

  const [refreshKey, setRefreshKey] = useState(0);
  const { data, loading, error } = useApiData(
    () => (farmId ? api.get<{ members: TeamMember[] }>(`/team?farm=${farmId}`) : Promise.resolve({ members: [] as TeamMember[] })),
    [farmId, refreshKey]
  );

  const [search, setSearch] = useState('');
  const members = useMemo(() => {
    const all = data?.members ?? [];
    const q = search.trim().toLowerCase();
    if (!q) return all;
    return all.filter((m) => `${m.name} ${m.email}`.toLowerCase().includes(q));
  }, [data, search]);

  const [showForm, setShowForm] = useState(false);
  const [form, setForm] = useState(EMPTY_FORM);
  const [formError, setFormError] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);
  const [actionError, setActionError] = useState<string | null>(null);
  const [resetTarget, setResetTarget] = useState<TeamMember | null>(null);

  async function handleAddMember(e: FormEvent) {
    e.preventDefault();
    if (!farmId) return;
    setFormError(null);
    setSubmitting(true);
    try {
      await api.post('/team', { farmId, ...form });
      setForm(EMPTY_FORM);
      setShowForm(false);
      setRefreshKey((k) => k + 1);
    } catch (err) {
      setFormError(err instanceof ApiError ? err.message : 'Could not add team member');
    } finally {
      setSubmitting(false);
    }
  }

  async function handleRoleChange(userId: number, role: string) {
    if (!farmId) return;
    setActionError(null);
    try {
      await api.put(`/team/${userId}`, { farmId, role });
      setRefreshKey((k) => k + 1);
    } catch (err) {
      setActionError(err instanceof ApiError ? err.message : 'Could not update role');
    }
  }

  async function handleRemove(userId: number, name: string) {
    if (!farmId) return;
    if (!window.confirm(`Remove ${name} from this farm?`)) return;
    setActionError(null);
    try {
      await api.del(`/team/${userId}?farm=${farmId}`);
      setRefreshKey((k) => k + 1);
    } catch (err) {
      setActionError(err instanceof ApiError ? err.message : 'Could not remove team member');
    }
  }

  return (
    <>
      <PageHeader title="Team" search={{ value: search, onChange: setSearch, placeholder: 'Search team…' }} />

      <div className="main-content">
        {!farmsLoading && ownedFarms.length === 0 ? (
          <EmptyState headline="No farms to manage" message="You need to own a farm before you can manage its team." />
        ) : (
          <>
            <div className="filter-row">
              <div className="filter-field">
                <label htmlFor="team-farm">Farm</label>
                <select id="team-farm" value={farmId ?? ''} onChange={(e) => setFarmId(Number(e.target.value))}>
                  {ownedFarms.map((f) => (
                    <option key={f.id} value={f.id}>
                      {f.name}
                    </option>
                  ))}
                </select>
              </div>
              <button type="button" className="btn btn-primary" style={{ marginLeft: 'auto' }} onClick={() => setShowForm((v) => !v)}>
                <UserPlus size={16} strokeWidth={2} />
                Add Team Member
              </button>
            </div>

            {showForm && (
              <Card title="Add Team Member">
                <form onSubmit={handleAddMember} style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
                  <p style={{ fontSize: 12, color: 'var(--on-surface-faint)', margin: 0 }}>
                    If the email already belongs to a KukuTrack user, they'll be added to this farm directly — name and
                    password are only needed for a brand-new account.
                  </p>
                  <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(180px, 1fr))', gap: 16 }}>
                    <div className="filter-field">
                      <label htmlFor="member-name">Name</label>
                      <input
                        id="member-name"
                        value={form.name}
                        onChange={(e) => setForm({ ...form, name: e.target.value })}
                        placeholder="Jane Doe"
                      />
                    </div>
                    <div className="filter-field">
                      <label htmlFor="member-email">Email</label>
                      <input
                        id="member-email"
                        type="email"
                        required
                        value={form.email}
                        onChange={(e) => setForm({ ...form, email: e.target.value })}
                        placeholder="jane@farm.com"
                      />
                    </div>
                    <div className="filter-field">
                      <label htmlFor="member-password">Password</label>
                      <input
                        id="member-password"
                        type="password"
                        value={form.password}
                        onChange={(e) => setForm({ ...form, password: e.target.value })}
                        placeholder="For new accounts only"
                      />
                    </div>
                    <div className="filter-field">
                      <label htmlFor="member-phone">Phone</label>
                      <input
                        id="member-phone"
                        value={form.phone}
                        onChange={(e) => setForm({ ...form, phone: e.target.value })}
                        placeholder="Optional"
                      />
                    </div>
                    <div className="filter-field">
                      <label htmlFor="member-role">Role</label>
                      <select
                        id="member-role"
                        value={form.role}
                        onChange={(e) => setForm({ ...form, role: e.target.value as 'worker' | 'manager' })}
                      >
                        <option value="worker">Worker</option>
                        <option value="manager">Manager</option>
                      </select>
                    </div>
                  </div>
                  {formError && <p style={{ fontSize: 12, color: 'var(--error-ink)', margin: 0 }}>{formError}</p>}
                  <div style={{ display: 'flex', gap: 12 }}>
                    <button type="submit" className="btn btn-primary" disabled={submitting}>
                      {submitting ? 'Adding…' : 'Add to farm'}
                    </button>
                    <button type="button" className="btn btn-ghost" onClick={() => setShowForm(false)}>
                      Cancel
                    </button>
                  </div>
                </form>
              </Card>
            )}

            {actionError && <p style={{ fontSize: 12, color: 'var(--error-ink)', margin: 0 }}>{actionError}</p>}

            {loading && <LoadingState />}
            {error && <ErrorState message={error} />}

            {data &&
              (members.length === 0 ? (
                <EmptyState message={search ? 'No team members match your search.' : 'No team members yet.'} />
              ) : (
                <div className="data-table-wrap">
                  <table className="data-table">
                    <thead>
                      <tr>
                        <th>Name</th>
                        <th>Email</th>
                        <th>Phone</th>
                        <th>Role</th>
                        <th></th>
                      </tr>
                    </thead>
                    <tbody>
                      {members.map((m) => (
                        <tr key={m.id}>
                          <td>{m.name}</td>
                          <td>{m.email}</td>
                          <td>{m.phone ?? '—'}</td>
                          <td>
                            {m.isOwner ? (
                              <Badge variant={ROLE_VARIANT[m.role]}>Owner</Badge>
                            ) : (
                              <select
                                value={m.role}
                                onChange={(e) => handleRoleChange(m.id, e.target.value)}
                                style={{
                                  padding: '4px 8px',
                                  borderRadius: 'var(--radius-sm)',
                                  border: '1px solid var(--outline)',
                                  fontSize: 12,
                                  fontFamily: 'inherit',
                                  background: 'var(--surface-bright)',
                                  color: 'var(--on-surface)',
                                }}
                              >
                                <option value="worker">Worker</option>
                                <option value="manager">Manager</option>
                              </select>
                            )}
                          </td>
                          <td className="is-numeric">
                            {!m.isOwner && (
                              <div style={{ display: 'flex', gap: 4, justifyContent: 'flex-end' }}>
                                <button
                                  type="button"
                                  className="btn btn-ghost"
                                  onClick={() => setResetTarget(m)}
                                  aria-label={`Reset password for ${m.name}`}
                                  style={{ padding: 8 }}
                                >
                                  <KeyRound size={16} strokeWidth={2} />
                                </button>
                                <button
                                  type="button"
                                  className="btn btn-ghost"
                                  onClick={() => handleRemove(m.id, m.name)}
                                  aria-label={`Remove ${m.name}`}
                                  style={{ padding: 8 }}
                                >
                                  <Trash2 size={16} strokeWidth={2} />
                                </button>
                              </div>
                            )}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              ))}
          </>
        )}
      </div>
      {resetTarget && farmId && (
        <ResetPasswordModal member={resetTarget} farmId={farmId} onClose={() => setResetTarget(null)} />
      )}
    </>
  );
}
