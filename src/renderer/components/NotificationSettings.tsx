import React from 'react';

interface NotificationSettingsProps {
  minutesBefore: number;
  onChange: (minutes: number) => void;
}

const NotificationSettings: React.FC<NotificationSettingsProps> = ({ minutesBefore, onChange }) => {
  return (
    <div style={{ margin: '24px 0' }}>
      <label style={{ fontWeight: 500, marginRight: 8 }}>
        Notify me
        <input
          type="number"
          min={1}
          max={60}
          value={minutesBefore}
          onChange={e => onChange(Number(e.target.value))}
          style={{ width: 50, margin: '0 8px' }}
        />
        minutes before each event
      </label>
    </div>
  );
};

export default NotificationSettings;
