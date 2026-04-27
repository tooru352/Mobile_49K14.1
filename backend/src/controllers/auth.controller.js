const jwt = require('jsonwebtoken');
const User = require('../models/User');

// ── Helper ────────────────────────────────────────────────────────────────────

/**
 * Tạo JWT token từ user ID.
 * Token hết hạn theo biến môi trường JWT_EXPIRES_IN (mặc định 7 ngày).
 * @param {string} id - MongoDB ObjectId của user
 * @returns {string} JWT token
 */
const signToken = (id) =>
  jwt.sign({ id }, process.env.JWT_SECRET, {
    expiresIn: process.env.JWT_EXPIRES_IN || '7d',
  });

// ── Controllers ───────────────────────────────────────────────────────────────

/**
 * POST /api/auth/register
 * Đăng ký tài khoản mới.
 *
 * Body: { name, email, phone, password, department?, jobTitle? }
 * Response: { success, token, data: user }
 *
 * Trả về 400 nếu email đã tồn tại.
 */
const register = async (req, res, next) => {
  try {
    const { name, email, phone, password, department, jobTitle } = req.body;

    // Kiểm tra email chưa được đăng ký
    const existing = await User.findOne({ email });
    if (existing) {
      return res.status(400).json({ success: false, message: 'Email already registered' });
    }

    // Tạo user — password sẽ được hash tự động qua pre-save hook
    const user = await User.create({ name, email, phone, password, department, jobTitle });
    const token = signToken(user._id);

    res.status(201).json({ success: true, token, data: user });
  } catch (error) {
    next(error);
  }
};

/**
 * POST /api/auth/login
 * Đăng nhập bằng email và mật khẩu.
 *
 * Body: { email, password }
 * Response: { success, token, data: user }
 *
 * Trả về 400 nếu thiếu thông tin,
 *         401 nếu sai email/mật khẩu,
 *         403 nếu tài khoản bị khóa.
 */
const login = async (req, res, next) => {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      return res.status(400).json({ success: false, message: 'Email and password are required' });
    }

    // Phải dùng .select('+password') vì password có select: false trong schema
    const user = await User.findOne({ email }).select('+password');
    if (!user || !(await user.comparePassword(password))) {
      return res.status(401).json({ success: false, message: 'Invalid email or password' });
    }

    // Kiểm tra tài khoản chưa bị khóa
    if (!user.isActive) {
      return res.status(403).json({ success: false, message: 'Account is deactivated' });
    }

    // Cập nhật trạng thái online cho user hiện tại
    await User.findByIdAndUpdate(
      user._id,
      { 
        isOnline: true,
        lastSeen: new Date()
      }
    );
    
    // Query lại user để lấy thông tin đầy đủ (không có password)
    const userWithoutPassword = await User.findById(user._id);
    
    console.log('═══════════════════════════════════════');
    console.log('🔐 LOGIN SUCCESS');
    console.log('═══════════════════════════════════════');
    console.log('📧 Email:', userWithoutPassword.email);
    console.log('👤 Name:', userWithoutPassword.name);
    console.log('🆔 ID:', userWithoutPassword._id);
    console.log('🟢 isOnline:', userWithoutPassword.isOnline);
    console.log('═══════════════════════════════════════');

    const token = signToken(user._id);
    res.json({ success: true, token, data: userWithoutPassword });
  } catch (error) {
    next(error);
  }
};

/**
 * POST /api/auth/logout
 * Đăng xuất — cập nhật trạng thái offline.
 * Yêu cầu token hợp lệ (middleware protect).
 *
 * Response: { success, message }
 */
const logout = async (req, res, next) => {
  try {
    await User.findByIdAndUpdate(req.user._id, {
      isOnline: false,
      lastSeen: new Date(),
    });
    res.json({ success: true, message: 'Logged out successfully' });
  } catch (error) {
    next(error);
  }
};

/**
 * GET /api/auth/me
 * Lấy thông tin user đang đăng nhập.
 * req.user đã được gắn bởi middleware protect.
 *
 * Response: { success, data: user }
 */
const getMe = async (req, res) => {
  res.json({ success: true, data: req.user });
};

/**
 * PATCH /api/auth/change-password
 * Đổi mật khẩu. Yêu cầu nhập mật khẩu hiện tại để xác nhận.
 *
 * Body: { currentPassword, newPassword }
 * Response: { success, message }
 *
 * Trả về 400 nếu mật khẩu hiện tại không đúng.
 */
const changePassword = async (req, res, next) => {
  try {
    const { currentPassword, newPassword } = req.body;

    // Lấy user kèm password để so sánh
    const user = await User.findById(req.user._id).select('+password');
    if (!(await user.comparePassword(currentPassword))) {
      return res.status(400).json({ success: false, message: 'Current password is incorrect' });
    }

    // Gán mật khẩu mới — pre-save hook sẽ tự hash
    user.password = newPassword;
    await user.save();

    res.json({ success: true, message: 'Password changed successfully' });
  } catch (error) {
    next(error);
  }
};

module.exports = { register, login, logout, getMe, changePassword };
