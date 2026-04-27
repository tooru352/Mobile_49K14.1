const multer = require('multer');
const cloudinary = require('../config/cloudinary');
const { Readable } = require('stream');

// Dùng memoryStorage — không lưu file xuống disk
const storage = multer.memoryStorage();

const fileFilter = (req, file, cb) => {
  const allowedExt = /\.(jpeg|jpg|png|gif|webp|bmp|mp4|mov|avi|mkv|webm)$/i;
  if (allowedExt.test(file.originalname)) {
    cb(null, true);
  } else {
    cb(new Error('Only image and video files are allowed'), false);
  }
};

// Upload cho posts/avatars - cho phép ảnh và video
const upload = multer({
  storage,
  fileFilter,
  limits: { fileSize: 50 * 1024 * 1024 }, // 50 MB để hỗ trợ video
});

// Upload cho chat - cho phép tất cả file types
const uploadChat = multer({
  storage,
  limits: { fileSize: 10 * 1024 * 1024 }, // 10 MB
});

/**
 * Upload buffer lên Cloudinary, trả về secure_url
 * @param {Buffer} buffer
 * @param {string} folder - thư mục trên Cloudinary
 * @returns {Promise<string>} URL ảnh
 */
const uploadToCloudinary = (buffer, folder = 'fourpoint') => {
  return new Promise((resolve, reject) => {
    console.log('🌩️ Cloudinary config:', {
      cloud_name: process.env.CLOUDINARY_CLOUD_NAME,
      api_key: process.env.CLOUDINARY_API_KEY ? '***' : 'NOT SET',
      api_secret: process.env.CLOUDINARY_API_SECRET ? '***' : 'NOT SET',
    });
    
    const stream = cloudinary.uploader.upload_stream(
      { folder, resource_type: 'auto' }, // 'auto' để hỗ trợ cả ảnh và file
      (error, result) => {
        if (error) {
          console.error('❌ Cloudinary error:', error);
          return reject(error);
        }
        console.log('✅ Cloudinary result:', result.secure_url);
        resolve(result.secure_url);
      }
    );
    Readable.from(buffer).pipe(stream);
  });
};

module.exports = upload;
module.exports.uploadChat = uploadChat;
module.exports.uploadToCloudinary = uploadToCloudinary;
