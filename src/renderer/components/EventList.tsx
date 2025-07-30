import React from 'react';
import type { Event } from '../api/events';

interface EventListProps {
  events: Event[];
  onRecord: (eventId: string) => void;
}

const EventList: React.FC<EventListProps> = ({ events, onRecord }) => {
  if (events.length === 0) {
    return <div style={{ marginTop: 32, textAlign: 'center' }}>No events scheduled.</div>;
  }
  return (
    <div style={{ display: 'flex', flexWrap: 'wrap', gap: 24, marginTop: 32 }}>
      {events.map((event) => (
        <div
          key={event.id}
          style={{
            border: '1px solid #ddd',
            borderRadius: 8,
            padding: 24,
            minWidth: 260,
            boxShadow: '0 2px 8px #f3f3f3',
            background: '#fff',
          }}
        >
          <h3 style={{ margin: '0 0 8px 0' }}>{event.title}</h3>
          <div style={{ color: '#666', marginBottom: 12 }}>
            Scheduled: {new Date(event.scheduledTime).toLocaleString()}
          </div>
          <button
            onClick={() => onRecord(event.id)}
            style={{
              background: '#1976d2',
              color: '#fff',
              border: 'none',
              borderRadius: 4,
              padding: '8px 16px',
              cursor: 'pointer',
              fontWeight: 600,
            }}
          >
            Record Now
          </button>
        </div>
      ))}
    </div>
  );
};

export default EventList;
