const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');

/**
 * Schema người dùng trong hệ thống FourPoint Hotel.
 *
 * Phân quyền 3 cấp:
 *   - staff   : nhân viên thông thường
 *   - manager : quản lý (có thể khóa tài khoản, sửa thông tin nhân viên)
 *   - admin   : toàn quyền (sửa role, xóa bài viết, quản lý tất cả)
 */
const userSchema = new mongoose.Schema(
  {
    // ── Thông tin cơ bản ────────────────────────────────────────────────────
    name: {
      type: String,
      required: [true, 'Name is required'],
      trim: true,
    },
    email: {
      type: String,
      required: [true, 'Email is required'],
      unique: true,      // mỗi email chỉ đăng ký 1 lần
      lowercase: true,
      trim: true,
    },
    phone: {
      type: String,
      trim: true,
    },

    // ── Bảo mật ─────────────────────────────────────────────────────────────
    password: {
      type: String,
      required: [true, 'Password is required'],
      minlength: 6,
      select: false,     // không trả về password trong query mặc định
    },

    // ── Hồ sơ ───────────────────────────────────────────────────────────────
    avatarUrl: {
      type: String,
      default: null,     // null = dùng initials thay thế
    },
    department: {
      type: String,
      // Danh sách bộ phận cố định theo cơ cấu khách sạn
      enum: [
        'Lễ tân', 'Buồng phòng', 'Kỹ thuật', 'Dịch vụ phòng',
        'Bảo vệ', 'Nhà hàng', 'Kế toán', 'Marketing', 'Quản lý', 'Khác',
      ],
      default: 'Khác',
    },
    role: {
      type: String,
      enum: ['staff', 'manager', 'admin'],
      default: 'staff',
    },
    jobTitle: {
      type: String,
      default: '',       // VD: "Lễ tân", "Kỹ thuật viên"
    },

    // ── Trạng thái hoạt động ─────────────────────────────────────────────────
    isOnline: {
      type: Boolean,
      default: false,    // cập nhật khi login/logout
    },
    isActive: {
      type: Boolean,
      default: true,     // false = tài khoản bị khóa, không thể đăng nhập
    },
    lastSeen: {
      type: Date,
      default: Date.now,
    },

    // ── Quan hệ tổ chức ──────────────────────────────────────────────────────
    managerId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',       // tham chiếu đến user khác là người quản lý trực tiếp
      default: null,
    },
  },
  {
    timestamps: true,    // tự động thêm createdAt và updatedAt
  }
);

// ── Middleware ────────────────────────────────────────────────────────────────

/**
 * Hash mật khẩu trước khi lưu vào database.
 * Chỉ hash khi field password bị thay đổi (tránh hash lại khi save các field khác).
 */
userSchema.pre('save', async function (next) {
  if (!this.isModified('password')) return next();
  this.password = await bcrypt.hash(this.password, 12); // cost factor 12
  next();
});

// ── Instance methods ──────────────────────────────────────────────────────────

/**
 * So sánh mật khẩu người dùng nhập với hash trong database.
 * @param {string} candidatePassword - mật khẩu chưa hash
 * @returns {Promise<boolean>}
 */
userSchema.methods.comparePassword = async function (candidatePassword) {
  return bcrypt.compare(candidatePassword, this.password);
};

/**
 * Loại bỏ field password khỏi JSON response.
 * Đảm bảo mật khẩu không bao giờ được trả về cho client.
 */
userSchema.methods.toJSON = function () {
  const obj = this.toObject();
  delete obj.password;
  return obj;
};

module.exports = mongoose.model('User', userSchema);
