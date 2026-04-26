const express = require('express');
const router = express.Router();
const {
  getPosts, getPostById, createPost, updatePost, deletePost, toggleLike, getPostLikes,
} = require('../controllers/post.controller');
const { protect } = require('../middleware/auth.middleware');
const upload = require('../middleware/upload.middleware');
const { uploadToCloudinary } = require('../middleware/upload.middleware');

router.get('/', protect, getPosts);
router.post('/', protect, upload.single('image'), createPost);

// Upload ảnh riêng lên Cloudinary — phải đặt TRƯỚC /:id để không bị match nhầm
router.post('/upload-image', protect, upload.single('image'), async (req, res) => {
  try {
    console.log('📤 Upload endpoint called');
    console.log('File:', req.file ? `${req.file.originalname} (${req.file.size} bytes)` : 'No file');
    
    if (!req.file) {
      return res.status(400).json({ success: false, message: 'No file uploaded' });
    }
    
    console.log('🔄 Uploading to Cloudinary...');
    const url = await uploadToCloudinary(req.file.buffer, 'fourpoint/posts');
    console.log('✅ Upload success:', url);
    res.json({ success: true, url });
  } catch (error) {
    console.error('❌ Upload error:', error.message);
    console.error('Full error:', error);
    res.status(500).json({ success: false, message: error.message });
  }
});

router.get('/:id', protect, getPostById);
router.patch('/:id', protect, upload.single('image'), updatePost);
router.delete('/:id', protect, deletePost);
router.post('/:id/like', protect, toggleLike);
router.get('/:id/likes', protect, getPostLikes);

module.exports = router;
