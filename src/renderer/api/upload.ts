// Mock chunked upload API for AutoAdvise

export interface UploadChunkResult {
  chunkIndex: number;
  success: boolean;
}

export async function uploadChunk(chunk: Blob, chunkIndex: number, uploadId: string): Promise<UploadChunkResult> {
  // Real upload to backend
  const formData = new FormData();
  formData.append('chunk', chunk);
  const res = await fetch(`http://localhost:4000/uploads/${uploadId}/chunk/${chunkIndex}`, {
    method: 'POST',
    body: formData
  });
  if (!res.ok) throw new Error('Network error');
  return { chunkIndex, success: true };
}

export async function completeUpload(uploadId?: string): Promise<void> {
  if (!uploadId) return;
  await fetch(`http://localhost:4000/uploads/${uploadId}/complete`, {
    method: 'POST',
  });
}

// Query backend for already uploaded chunks for a given uploadId
export async function getUploadedChunks(uploadId: string): Promise<number[]> {
  const res = await fetch(`http://localhost:4000/uploads/${uploadId}/chunks`);
  if (!res.ok) return [];
  const data = await res.json();
  return data.uploadedChunks || [];
}
