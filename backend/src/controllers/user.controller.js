const User = require('../models/User');
const { uploadToCloudinary } = require('../middleware/upload.middleware');

/**
 * Controller quản lý người dùng.
 *
 * Phân quyền:
 *   - Staff   : chỉ sửa chính mình (tên, phone, jobTitle, avatar)
 *   - Manager : sửa department, jobTitle, managerId, isActive của người khác
 *               (không được sửa tài khoản admin)
 *   - Admin   : toàn quyền kể cả đổi role
 */

/**
 * GET /api/users
 * Lấy danh sách tất cả người dùng (kể cả tài khoản bị khóa).
 *
 * Query params:
 *   - department: lọc theo bộ phận
 *   - search    : tìm kiếm theo tên, email, chức vụ (case-insensitive)
 *   - isOnline  : lọc theo trạng thái online ('true')
 *
 * Sắp xếp: tài khoản active trước, sau đó theo tên A-Z.
 */
const getUsers = async (req, res, next) => {
  try {
    const { department, search, isOnline } = req.query;
    console.log(`📋 getUsers called with: department=${department}, search=${search}, isOnline=${isOnline}`);
    
    const filter = {}; // không filter isActive để hiển thị cả tài khoản bị khóa

    if (department) filter.department = department;
    if (isOnline === 'true') {
      filter.isOnline = true;
      console.log('🔍 Filtering for isOnline: true');
    }

    // Tìm kiếm full-text trên nhiều field
    if (search) {
      filter.$or = [
        { name: { $regex: search, $options: 'i' } },
        { email: { $regex: search, $options: 'i' } },
        { jobTitle: { $regex: search, $options: 'i' } },
      ];
    }

    console.log('🔎 Filter:', JSON.stringify(filter));
    
    const users = await User.find(filter)
      .sort({ isActive: -1, name: 1 }) // active trước, rồi sort tên
      .populate('managerId', 'name jobTitle department'); // lấy thông tin người quản lý

    console.log(`✅ Found ${users.length} users`);
    for (const u of users) {
      console.log(`  - ${u.name} (${u.email}) isOnline: ${u.isOnline}`);
    }

    res.json({ success: true, data: users });
  } catch (error) {
    next(error);
  }
};

/**
 * GET /api/users/:id
 * Lấy thông tin chi tiết một user theo MongoDB ObjectId.
 * Trả về 404 nếu không tìm thấy.
 */
const getUserById = async (req, res, next) => {
  try {
    const user = await User.findById(req.params.id)
      .populate('managerId', 'name jobTitle department');

    if (!user) {
      return res.status(404).json({ success: false, message: 'User not found' });
    }

    res.json({ success: true, data: user });
  } catch (error) {
    next(error);
  }
};

/**
 * PATCH /api/users/:id
 * Cập nhật thông tin user với phân quyền chặt chẽ.
 *
 * Body: { name?, phone?, department?, jobTitle?, avatarUrl?, role?, managerId?, isActive? }
 *
 * Quy tắc phân quyền:
 *   - Tất cả: chỉ sửa chính mình nếu không có quyền cao hơn
 *   - Manager: sửa managerId, isActive của người khác (trừ admin)
 *   - Admin  : sửa tất cả kể cả role và isActive
 */
const updateUser = async (req, res, next) => {
  try {
    const { name, phone, department, jobTitle, avatarUrl, role, managerId, isActive } = req.body;

    const isSelf    = req.user._id.toString() === req.params.id;
    const isAdmin   = req.user.role === 'admin';
    const isManager = req.user.role === 'manager';

    // Từ chối nếu không phải chính mình và không có quyền quản lý
    if (!isSelf && !isAdmin && !isManager) {
      return res.status(403).json({ success: false, message: 'Not authorized' });
    }

    // Manager không được sửa tài khoản admin
    if (isManager && !isAdmin) {
      const targetUser = await User.findById(req.params.id);
      if (targetUser && targetUser.role === 'admin') {
        return res.status(403).json({ success: false, message: 'Manager cannot modify admin accounts' });
      }
    }

    // Các field cơ bản — ai cũng có thể cập nhật (cho chính mình)
    const updateData = { name, phone, department, jobTitle };

    // Nếu upload file avatar → upload lên Cloudinary
    if (req.file) {
      updateData.avatarUrl = await uploadToCloudinary(req.file.buffer, 'fourpoint/avatars');
    } else if (avatarUrl !== undefined) {
      updateData.avatarUrl = avatarUrl;
    }

    // Admin: được đổi role, managerId, khóa/mở tài khoản
    if (isAdmin) {
      if (role      !== undefined) updateData.role      = role;
      if (managerId !== undefined) updateData.managerId = managerId || null;
      if (isActive  !== undefined) updateData.isActive  = isActive;
    }

    // Manager: được đổi managerId và khóa/mở tài khoản của người khác
    if (isManager && !isSelf) {
      if (managerId !== undefined) updateData.managerId = managerId || null;
      if (isActive  !== undefined) updateData.isActive  = isActive;
    }

    // Xóa các field undefined để không ghi đè giá trị cũ bằng undefined
    Object.keys(updateData).forEach(k => updateData[k] === undefined && delete updateData[k]);

    const user = await User.findByIdAndUpdate(
      req.params.id,
      updateData,
      { new: true, runValidators: true } // trả về document mới sau update
    ).populate('managerId', 'name jobTitle department');

    if (!user) {
      return res.status(404).json({ success: false, message: 'User not found' });
    }

    res.json({ success: true, data: user });
  } catch (error) {
    next(error);
  }
};

/**
 * DELETE /api/users/:id
 * Soft delete: đặt isActive = false thay vì xóa khỏi database.
 * Chỉ admin mới có quyền (được kiểm soát bởi middleware requireAdmin ở route).
 *
 * Trả về 404 nếu không tìm thấy user.
 */
const deleteUser = async (req, res, next) => {
  try {
    const user = await User.findByIdAndUpdate(
      req.params.id,
      { isActive: false },
      { new: true }
    );

    if (!user) {
      return res.status(404).json({ success: false, message: 'User not found' });
    }

    res.json({ success: true, message: 'User deactivated' });
  } catch (error) {
    next(error);
  }
};

module.exports = { getUsers, getUserById, updateUser, deleteUser };
