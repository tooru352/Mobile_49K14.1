const express = require('express');
const router = express.Router();
const { register, login, logout, getMe, changePassword } = require('../controllers/auth.controller');
const { protect } = require('../middleware/auth.middleware');

/**
 * Routes xác thực người dùng.
 * Base path: /api/auth
 *
 * Public routes (không cần token):
 *   POST /register       - Đăng ký tài khoản mới
 *   POST /login          - Đăng nhập, nhận JWT token
 *
 * Protected routes (cần token hợp lệ):
 *   POST /logout         - Đăng xuất, cập nhật trạng thái offline
 *   GET  /me             - Lấy thông tin user đang đăng nhập
 *   PATCH /change-password - Đổi mật khẩu
 */

router.post('/register', register);
router.post('/login', login);
router.post('/logout', protect, logout);
router.get('/me', protect, getMe);
router.patch('/change-password', protect, changePassword);

module.exports = router;
