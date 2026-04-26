const express = require('express');
const router = express.Router();
const { getUsers, getUserById, updateUser, deleteUser } = require('../controllers/user.controller');
const { protect, requireAdmin } = require('../middleware/auth.middleware');
const upload = require('../middleware/upload.middleware');
const { uploadToCloudinary } = require('../middleware/upload.middleware');

router.get('/', protect, getUsers);
router.get('/:id', protect, getUserById);

// Upload avatar riêng lên Cloudinary — folder fourpoint/avatars
router.post('/upload-avatar', protect, upload.single('image'), async (req, res) => {
  try {
    if (!req.file) {
      return res.status(400).json({ success: false, message: 'No file uploaded' });
    }
    const url = await uploadToCloudinary(req.file.buffer, 'fourpoint/avatars');
    res.json({ success: true, url });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
});

// upload.single('avatar') xử lý multipart/form-data nếu có upload ảnh đại diện
router.patch('/:id', protect, upload.single('avatar'), updateUser);

// requireAdmin đảm bảo chỉ admin mới xóa được user
router.delete('/:id', protect, requireAdmin, deleteUser);

module.exports = router;
