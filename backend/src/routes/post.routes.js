const express = require('express');
const router = express.Router();
const {
  getPosts, getPostById, createPost, updatePost, deletePost, toggleLike, getPostLikes,
} = require('../controllers/post.controller');
const { protect } = require('../middleware/auth.middleware');
const upload = require('../middleware/upload.middleware');

router.get('/', protect, getPosts);
router.post('/', protect, upload.single('image'), createPost);

// Upload ảnh riêng — phải đặt TRƯỚC /:id để không bị match nhầm
router.post('/upload-image', protect, upload.single('image'), (req, res) => {
  if (!req.file) {
    return res.status(400).json({ success: false, message: 'No file uploaded' });
  }
  res.json({ success: true, url: `/uploads/${req.file.filename}` });
});

router.get('/:id', protect, getPostById);
router.patch('/:id', protect, upload.single('image'), updatePost);
router.delete('/:id', protect, deletePost);
router.post('/:id/like', protect, toggleLike);
router.get('/:id/likes', protect, getPostLikes);

module.exports = router;
