const jwt = require('jsonwebtoken');
const User = require('../models/User');

/**
 * Middleware xác thực JWT token.
 *
 * Quy trình:
 * 1. Lấy token từ header Authorization (dạng "Bearer <token>")
 * 2. Verify token bằng JWT_SECRET
 * 3. Tìm user trong database theo id trong token
 * 4. Kiểm tra tài khoản còn hoạt động (isActive)
 * 5. Gắn user vào req.user để các handler tiếp theo sử dụng
 *
 * Trả về 401 nếu token không hợp lệ, hết hạn, hoặc user bị khóa.
 */
const protect = async (req, res, next) => {
  try {
    const authHeader = req.headers.authorization;

    // Kiểm tra header có đúng định dạng "Bearer <token>"
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return res.status(401).json({ success: false, message: 'Not authorized, no token' });
    }

    const token = authHeader.split(' ')[1];

    // Verify và giải mã token — ném lỗi nếu hết hạn hoặc sai chữ ký
    const decoded = jwt.verify(token, process.env.JWT_SECRET);

    // Tìm user và kiểm tra tài khoản còn hoạt động
    const user = await User.findById(decoded.id);
    if (!user || !user.isActive) {
      return res.status(401).json({ success: false, message: 'User not found or inactive' });
    }

    req.user = user; // gắn user vào request để dùng ở các middleware/handler sau
    next();
  } catch (error) {
    // jwt.verify ném lỗi khi token sai hoặc hết hạn
    return res.status(401).json({ success: false, message: 'Token invalid or expired' });
  }
};

/**
 * Middleware kiểm tra quyền Manager hoặc Admin.
 * Dùng sau middleware [protect].
 * Trả về 403 nếu user là staff.
 */
const requireManager = (req, res, next) => {
  if (req.user.role === 'staff') {
    return res.status(403).json({ success: false, message: 'Manager or Admin access required' });
  }
  next();
};

/**
 * Middleware kiểm tra quyền Admin.
 * Dùng sau middleware [protect].
 * Trả về 403 nếu user không phải admin.
 */
const requireAdmin = (req, res, next) => {
  if (req.user.role !== 'admin') {
    return res.status(403).json({ success: false, message: 'Admin access required' });
  }
  next();
};

module.exports = { protect, requireManager, requireAdmin };
