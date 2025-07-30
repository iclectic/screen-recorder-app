const express = require('express');
const fs = require('fs');
const path = require('path');
const cors = require('cors');
const multer = require('multer');

const app = express();
const PORT = 4000;
const UPLOADS_DIR = path.join(__dirname, 'uploads');

app.use(cors());
app.use(express.json());

// Ensure uploads directory exists
if (!fs.existsSync(UPLOADS_DIR)) {
  fs.mkdirSync(UPLOADS_DIR);
}

// Multer setup for chunk uploads
const storage = multer.memoryStorage();
const upload = multer({ storage });

// POST /uploads/:uploadId/chunk/:chunkIndex
app.post('/uploads/:uploadId/chunk/:chunkIndex', upload.single('chunk'), (req, res) => {
  const { uploadId, chunkIndex } = req.params;
  const uploadDir = path.join(UPLOADS_DIR, uploadId);
  if (!fs.existsSync(uploadDir)) {
    fs.mkdirSync(uploadDir, { recursive: true });
  }
  const chunkPath = path.join(uploadDir, chunkIndex);
  fs.writeFile(chunkPath, req.file.buffer, err => {
    if (err) return res.status(500).json({ success: false });
    res.json({ success: true, chunkIndex: Number(chunkIndex) });
  });
});

// GET /uploads/:uploadId/chunks
app.get('/uploads/:uploadId/chunks', (req, res) => {
  const { uploadId } = req.params;
  const uploadDir = path.join(UPLOADS_DIR, uploadId);
  if (!fs.existsSync(uploadDir)) {
    return res.json({ uploadedChunks: [] });
  }
  const files = fs.readdirSync(uploadDir);
  const uploadedChunks = files.map(f => parseInt(f, 10)).filter(n => !isNaN(n));
  res.json({ uploadedChunks });
});

// POST /uploads/:uploadId/complete
app.post('/uploads/:uploadId/complete', (req, res) => {
  const { uploadId } = req.params;
  const uploadDir = path.join(UPLOADS_DIR, uploadId);
  const outputFile = path.join(uploadDir, 'final.webm');
  if (!fs.existsSync(uploadDir)) {
    return res.status(404).json({ success: false, message: 'Upload not found' });
  }
  // Get all chunk files, sort numerically
  let files = fs.readdirSync(uploadDir).filter(f => !isNaN(f)).sort((a, b) => Number(a) - Number(b));
  if (files.length === 0) {
    return res.status(400).json({ success: false, message: 'No chunks found' });
  }
  // Merge chunks
  const writeStream = fs.createWriteStream(outputFile);
  (function merge(i) {
    if (i >= files.length) {
      writeStream.end();
      // Optionally remove chunk files
      files.forEach(f => fs.unlinkSync(path.join(uploadDir, f)));
      return res.json({ success: true, file: outputFile });
    }
    const chunkPath = path.join(uploadDir, files[i]);
    const readStream = fs.createReadStream(chunkPath);
    readStream.pipe(writeStream, { end: false });
    readStream.on('end', () => merge(i + 1));
    readStream.on('error', err => res.status(500).json({ success: false, error: err.message }));
  })(0);
});

app.listen(PORT, () => {
  console.log(`Upload server running on http://localhost:${PORT}`);
});
