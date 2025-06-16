// Mock chunked upload API for AutoAdvise

export interface UploadChunkResult {
  chunkIndex: number;
  success: boolean;
}

export async function uploadChunk(chunk: Blob, chunkIndex: number): Promise<UploadChunkResult> {
  // Simulate network latency and random failure
  await new Promise(res => setTimeout(res, 400));
  if (Math.random() < 0.1) throw new Error('Network error');
  return { chunkIndex, success: true };
}

export async function completeUpload(): Promise<void> {
  await new Promise(res => setTimeout(res, 300));
}
