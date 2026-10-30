const fs = require('fs');
const path = require('path');
const multer = require('multer');
const env = require('../config/env');
const AppError = require('../utils/AppError');

const enquiryPhotosDir = path.join(env.uploadRoot, 'enquiry-photos');

if (!fs.existsSync(enquiryPhotosDir)) {
  fs.mkdirSync(enquiryPhotosDir, { recursive: true });
}

const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    cb(null, enquiryPhotosDir);
  },
  filename: (req, file, cb) => {
    const ext = path.extname(file.originalname || '').toLowerCase() || '.jpg';
    const safeExt = ['.jpg', '.jpeg', '.png', '.webp'].includes(ext)
      ? ext
      : '.jpg';
    cb(
      null,
      `enquiry-${Date.now()}-${Math.round(Math.random() * 1e9)}${safeExt}`
    );
  },
});

function fileFilter(req, file, cb) {
  const allowed = ['image/jpeg', 'image/png', 'image/webp', 'image/jpg'];
  if (!allowed.includes(file.mimetype)) {
    cb(new AppError('Only JPG, PNG, or WEBP images are allowed', 400));
    return;
  }
  cb(null, true);
}

const uploadEnquiryPhoto = multer({
  storage,
  fileFilter,
  limits: {
    fileSize: env.maxFileSizeMb * 1024 * 1024,
  },
}).single('photo');

module.exports = {
  uploadEnquiryPhoto,
  enquiryPhotosDir,
};
