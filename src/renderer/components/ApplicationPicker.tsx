import React, { useState, useEffect } from 'react';

interface DesktopSource {
  id: string;
  name: string;
  thumbnail: string;
  appIcon: string | null;
  display_id: string;
  type: 'screen' | 'window';
}

interface ApplicationPickerProps {
  open: boolean;
  onSelect: (sourceId: string) => void;
  onCancel: () => void;
}

const ApplicationPicker: React.FC<ApplicationPickerProps> = ({ open, onSelect, onCancel }) => {
  const [sources, setSources] = useState<DesktopSource[]>([]);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [filter, setFilter] = useState<'all' | 'windows' | 'screens'>('all');

  useEffect(() => {
    if (open) {
      loadSources();
    }
  }, [open]);

  const loadSources = async () => {
    setLoading(true);
    setError(null);
    try {
      const availableSources = await window.electron?.ipcRenderer.invoke('get-available-sources') as DesktopSource[];
      setSources(availableSources || []);
    } catch (err) {
      setError('Failed to load available applications and screens');
      console.error('Error loading sources:', err);
    } finally {
      setLoading(false);
    }
  };

  const filteredSources = sources.filter(source => {
    if (filter === 'windows') return source.type === 'window';
    if (filter === 'screens') return source.type === 'screen';
    return true;
  });

  const handleSourceSelect = (sourceId: string) => {
    onSelect(sourceId);
  };

  if (!open) return null;

  return (
    <div
      style={{
        position: 'fixed',
        top: 0,
        left: 0,
        width: '100vw',
        height: '100vh',
        background: 'rgba(0,0,0,0.7)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        zIndex: 10000,
      }}
    >
      <div
        style={{
          background: '#fff',
          padding: 24,
          borderRadius: 12,
          maxWidth: '90vw',
          maxHeight: '90vh',
          width: 800,
          boxShadow: '0 4px 20px rgba(0,0,0,0.3)',
          display: 'flex',
          flexDirection: 'column',
        }}
      >
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 20 }}>
          <h2 style={{ margin: 0, fontSize: 24, color: '#333' }}>Select Application or Screen</h2>
          <button
            onClick={onCancel}
            style={{
              background: 'none',
              border: 'none',
              fontSize: 24,
              cursor: 'pointer',
              color: '#666',
              padding: 4,
            }}
          >
            ×
          </button>
        </div>

        {/* Filter buttons */}
        <div style={{ display: 'flex', gap: 8, marginBottom: 16 }}>
          <button
            onClick={() => setFilter('all')}
            style={{
              padding: '8px 16px',
              border: '1px solid #ddd',
              borderRadius: 6,
              background: filter === 'all' ? '#007bff' : '#fff',
              color: filter === 'all' ? '#fff' : '#333',
              cursor: 'pointer',
            }}
          >
            All
          </button>
          <button
            onClick={() => setFilter('windows')}
            style={{
              padding: '8px 16px',
              border: '1px solid #ddd',
              borderRadius: 6,
              background: filter === 'windows' ? '#007bff' : '#fff',
              color: filter === 'windows' ? '#fff' : '#333',
              cursor: 'pointer',
            }}
          >
            Applications
          </button>
          <button
            onClick={() => setFilter('screens')}
            style={{
              padding: '8px 16px',
              border: '1px solid #ddd',
              borderRadius: 6,
              background: filter === 'screens' ? '#007bff' : '#fff',
              color: filter === 'screens' ? '#fff' : '#333',
              cursor: 'pointer',
            }}
          >
            Screens
          </button>
          <button
            onClick={loadSources}
            style={{
              padding: '8px 16px',
              border: '1px solid #ddd',
              borderRadius: 6,
              background: '#f8f9fa',
              color: '#333',
              cursor: 'pointer',
              marginLeft: 'auto',
            }}
          >
            🔄 Refresh
          </button>
        </div>

        {/* Content area */}
        <div style={{ flex: 1, overflow: 'auto', minHeight: 300 }}>
          {loading && (
            <div style={{ textAlign: 'center', padding: 40, color: '#666' }}>
              Loading available applications and screens...
            </div>
          )}

          {error && (
            <div style={{ textAlign: 'center', padding: 40, color: '#dc3545' }}>
              {error}
              <br />
              <button
                onClick={loadSources}
                style={{
                  marginTop: 12,
                  padding: '8px 16px',
                  background: '#007bff',
                  color: '#fff',
                  border: 'none',
                  borderRadius: 4,
                  cursor: 'pointer',
                }}
              >
                Try Again
              </button>
            </div>
          )}

          {!loading && !error && filteredSources.length === 0 && (
            <div style={{ textAlign: 'center', padding: 40, color: '#666' }}>
              No {filter === 'all' ? 'sources' : filter} available
            </div>
          )}

          {!loading && !error && filteredSources.length > 0 && (
            <div
              style={{
                display: 'grid',
                gridTemplateColumns: 'repeat(auto-fill, minmax(200px, 1fr))',
                gap: 16,
                padding: 8,
              }}
            >
              {filteredSources.map((source) => (
                <div
                  key={source.id}
                  onClick={() => handleSourceSelect(source.id)}
                  style={{
                    border: '2px solid #e9ecef',
                    borderRadius: 8,
                    padding: 12,
                    cursor: 'pointer',
                    transition: 'all 0.2s ease',
                    background: '#fff',
                  }}
                  onMouseEnter={(e) => {
                    e.currentTarget.style.borderColor = '#007bff';
                    e.currentTarget.style.transform = 'translateY(-2px)';
                    e.currentTarget.style.boxShadow = '0 4px 12px rgba(0,123,255,0.2)';
                  }}
                  onMouseLeave={(e) => {
                    e.currentTarget.style.borderColor = '#e9ecef';
                    e.currentTarget.style.transform = 'translateY(0)';
                    e.currentTarget.style.boxShadow = 'none';
                  }}
                >
                  <div style={{ display: 'flex', alignItems: 'center', marginBottom: 8 }}>
                    {source.appIcon && (
                      <img
                        src={source.appIcon}
                        alt=""
                        style={{
                          width: 20,
                          height: 20,
                          marginRight: 8,
                          objectFit: 'contain',
                        }}
                      />
                    )}
                    <span
                      style={{
                        fontSize: 12,
                        color: source.type === 'screen' ? '#28a745' : '#007bff',
                        fontWeight: 'bold',
                        textTransform: 'uppercase',
                      }}
                    >
                      {source.type}
                    </span>
                  </div>
                  
                  <img
                    src={source.thumbnail}
                    alt={source.name}
                    style={{
                      width: '100%',
                      height: 100,
                      objectFit: 'cover',
                      borderRadius: 4,
                      marginBottom: 8,
                      background: '#f8f9fa',
                    }}
                  />
                  
                  <div
                    style={{
                      fontSize: 14,
                      fontWeight: 500,
                      color: '#333',
                      textAlign: 'center',
                      wordBreak: 'break-word',
                      lineHeight: 1.3,
                    }}
                  >
                    {source.name}
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>

        <div style={{ marginTop: 16, textAlign: 'center', color: '#666', fontSize: 12 }}>
          Click on any application or screen to start recording
        </div>
      </div>
    </div>
  );
};

export default ApplicationPicker;
