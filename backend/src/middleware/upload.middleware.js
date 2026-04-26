const multer = require('multer');
const cloudinary = require('../config/cloudinary');
const { Readable } = require('stream');

// Dùng memoryStorage — không lưu file xuống disk
const storage = multer.memoryStorage();

const fileFilter = (req, file, cb) => {
  const allowedExt = /\.(jpeg|jpg|png|gif|webp|bmp)$/i;
  if (allowedExt.test(file.originalname)) {
    cb(null, true);
  } else {
    cb(new Error('Only image files are allowed'), false);
  }
};

const upload = multer({
  storage,
  fileFilter,
  limits: { fileSize: 5 * 1024 * 1024 }, // 5 MB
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
      { folder, resource_type: 'image' },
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
module.exports.uploadToCloudinary = uploadToCloudinary;
