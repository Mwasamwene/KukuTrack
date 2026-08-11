import { useMemo, useState, type FormEvent } from 'react';
import { Pencil, Plus, Trash2 } from 'lucide-react';
import { api, ApiError } from '../api/client';
import type { Farm } from '../api/types';
import { useAuth } from '../context/AuthContext';
import { useApiData } from '../hooks/useApiData';
import { Badge, Card, EmptyState, ErrorState, LoadingState, Modal } from '../components/ui';
import PageHeader from '../components/PageHeader';

const EMPTY_FORM = { name: '', location: '', phone: '' };

function FarmFormFields({
  form,
  onChange,
}: {
  form: typeof EMPTY_FORM;
  onChange: (form: typeof EMPTY_FORM) => void;
}) {
  return (
    <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(180px, 1fr))', gap: 16 }}>
      <div className="filter-field">
        <label htmlFor="farm-name">Farm name</label>
        <input
          id="farm-name"
          required
          value={form.name}
          onChange={(e) => onChange({ ...form, name: e.target.value })}
          placeholder="e.g. Kuku Farm"
        />
      </div>
      <div className="filter-field">
        <label htmlFor="farm-location">Location</label>
        <input
          id="farm-location"
          value={form.location}
          onChange={(e) => onChange({ ...form, location: e.target.value })}
          placeholder="Town / County"
        />
      </div>
      <div className="filter-field">
        <label htmlFor="farm-phone">Contact phone</label>
        <input
          id="farm-phone"
          value={form.phone}
          onChange={(e) => onChange({ ...form, phone: e.target.value })}
          placeholder="+255 700 000 000"
        />
      </div>
    </div>
  );
}

function EditFarmModal({ farm, onClose, onSaved }: { farm: Farm; onClose: () => void; onSaved: () => void }) {
  const [form, setForm] = useState({ name: farm.name, location: farm.location ?? '', phone: farm.phone ?? '' });
  const [error, setError] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    setError(null);
    setSubmitting(true);
    try {
      await api.put(`/farms/${farm.id}`, form);
      onSaved();
      onClose();
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Could not update farm');
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <Modal title="Edit Farm" onClose={onClose}>
      <form onSubmit={handleSubmit} style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
        <FarmFormFields form={form} onChange={setForm} />
        {error && <p style={{ fontSize: 12, color: 'var(--error-ink)', margin: 0 }}>{error}</p>}
        <div style={{ display: 'flex', gap: 12 }}>
          <button type="submit" className="btn btn-primary" disabled={submitting}>
            {submitting ? 'Saving…' : 'Save changes'}
          </button>
          <button type="button" className="btn btn-ghost" onClick={onClose}>
            Cancel
          </button>
        </div>
      </form>
    </Modal>
  );
}

export default function FarmsPage() {
  const { user } = useAuth();
  const [search, setSearch] = useState('');
  const [refreshKey, setRefreshKey] = useState(0);
  const { data, loading, error } = useApiData(() => api.get<{ farms: Farm[] }>('/farms'), [refreshKey]);

  const farms = useMemo(() => {
    const all = data?.farms ?? [];
    const q = search.trim().toLowerCase();
    if (!q) return all;
    return all.filter((f) => `${f.name} ${f.location ?? ''}`.toLowerCase().includes(q));
  }, [data, search]);

  const [showForm, setShowForm] = useState(false);
  const [form, setForm] = useState(EMPTY_FORM);
  const [formError, setFormError] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);
  const [actionError, setActionError] = useState<string | null>(null);
  const [editTarget, setEditTarget] = useState<Farm | null>(null);

  async function handleAddFarm(e: FormEvent) {
    e.preventDefault();
    setFormError(null);
    setSubmitting(true);
    try {
      await api.post('/farms', form);
      setForm(EMPTY_FORM);
      setShowForm(false);
      setRefreshKey((k) => k + 1);
    } catch (err) {
      setFormError(err instanceof ApiError ? err.message : 'Could not create farm');
    } finally {
      setSubmitting(false);
    }
  }

  async function handleDelete(farm: Farm) {
    if (!window.confirm(`Delete "${farm.name}"? This only works if it has no flocks, sales, or other records yet.`)) return;
    setActionError(null);
    try {
      await api.del(`/farms/${farm.id}`);
      setRefreshKey((k) => k + 1);
    } catch (err) {
      setActionError(err instanceof ApiError ? err.message : 'Could not delete farm');
    }
  }

  return (
    <>
      <PageHeader title="Farms" search={{ value: search, onChange: setSearch, placeholder: 'Search farms…' }} />

      <div className="main-content">
        <div className="filter-row">
          <button
            type="button"
            className="btn btn-primary"
            style={{ marginLeft: 'auto' }}
            onClick={() => setShowForm((v) => !v)}
          >
            <Plus size={16} strokeWidth={2} />
            Add Farm
          </button>
        </div>

        {showForm && (
          <Card title="Add Farm">
            <form onSubmit={handleAddFarm} style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
              <FarmFormFields form={form} onChange={setForm} />
              {formError && <p style={{ fontSize: 12, color: 'var(--error-ink)', margin: 0 }}>{formError}</p>}
              <div style={{ display: 'flex', gap: 12 }}>
                <button type="submit" className="btn btn-primary" disabled={submitting}>
                  {submitting ? 'Creating…' : 'Create farm'}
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
          (farms.length === 0 ? (
            <EmptyState
              message={search ? 'No farms match your search.' : 'No farms yet. Create one to get started.'}
            />
          ) : (
            <div className="data-table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th>Name</th>
                    <th>Location</th>
                    <th>Phone</th>
                    <th>Role</th>
                    <th></th>
                  </tr>
                </thead>
                <tbody>
                  {farms.map((f) => {
                    const isOwner = f.ownerId === user?.id;
                    return (
                      <tr key={f.id}>
                        <td>{f.name}</td>
                        <td>{f.location ?? '—'}</td>
                        <td>{f.phone ?? '—'}</td>
                        <td>
                          <Badge variant={isOwner ? 'green' : 'default'}>{isOwner ? 'Owner' : 'Member'}</Badge>
                        </td>
                        <td className="is-numeric">
                          {isOwner && (
                            <div style={{ display: 'flex', gap: 4, justifyContent: 'flex-end' }}>
                              <button
                                type="button"
                                className="btn btn-ghost"
                                onClick={() => setEditTarget(f)}
                                aria-label={`Edit ${f.name}`}
                                style={{ padding: 8 }}
                              >
                                <Pencil size={16} strokeWidth={2} />
                              </button>
                              <button
                                type="button"
                                className="btn btn-ghost"
                                onClick={() => handleDelete(f)}
                                aria-label={`Delete ${f.name}`}
                                style={{ padding: 8 }}
                              >
                                <Trash2 size={16} strokeWidth={2} />
                              </button>
                            </div>
                          )}
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          ))}
      </div>
      {editTarget && (
        <EditFarmModal farm={editTarget} onClose={() => setEditTarget(null)} onSaved={() => setRefreshKey((k) => k + 1)} />
      )}
    </>
  );
}
