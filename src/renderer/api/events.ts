// Mock event API for AutoAdvise

export interface Event {
  id: string;
  title: string;
  scheduledTime: string; // ISO string
}

export async function fetchEvents(): Promise<Event[]> {
  // Simulate network latency
  await new Promise(res => setTimeout(res, 600));
  // Return mock events
  return [
    {
      id: '1',
      title: 'Team Sync Meeting',
      scheduledTime: new Date(Date.now() + 3600 * 1000).toISOString(),
    },
    {
      id: '2',
      title: 'Client Demo',
      scheduledTime: new Date(Date.now() + 7200 * 1000).toISOString(),
    },
    {
      id: '3',
      title: '1:1 with Manager',
      scheduledTime: new Date(Date.now() + 10800 * 1000).toISOString(),
    },
  ];
}
