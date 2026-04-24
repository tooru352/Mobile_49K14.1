const express = require('express');
const router = express.Router();
const { getUsers, getUserById, updateUser, deleteUser } = require('../controllers/user.controller');
const { protect, requireAdmin } = require('../middleware/auth.middleware');
const upload = require('../middleware/upload.middleware');

/**
 * Routes quản lý người dùng.
 * Base path: /api/users
 * Tất cả routes đều yêu cầu token hợp lệ (middleware protect).
 *
 * Phân quyền chi tiết được xử lý trong controller:
 *   GET  /              - Lấy danh sách users (tất cả roles)
 *   GET  /:id           - Lấy chi tiết user (tất cả roles)
 *   PATCH /:id          - Cập nhật user (staff: chính mình, manager/admin: người khác)
 *   DELETE /:id         - Soft delete user (chỉ admin)
 */

router.get('/', protect, getUsers);
router.get('/:id', protect, getUserById);

// upload.single('avatar') xử lý multipart/form-data nếu có upload ảnh đại diện
router.patch('/:id', protect, upload.single('avatar'), updateUser);

// requireAdmin đảm bảo chỉ admin mới xóa được user
router.delete('/:id', protect, requireAdmin, deleteUser);

module.exports = router;
