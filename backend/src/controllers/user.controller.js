const User = require('../models/User');

// GET /api/users
const getUsers = async (req, res, next) => {
  try {
    const { department, search, isOnline } = req.query;
    // Không filter isActive — hiển thị tất cả kể cả tài khoản bị khóa
    const filter = {};

    if (department) filter.department = department;
    if (isOnline === 'true') filter.isOnline = true;
    if (search) {
      filter.$or = [
        { name: { $regex: search, $options: 'i' } },
        { email: { $regex: search, $options: 'i' } },
        { jobTitle: { $regex: search, $options: 'i' } },
      ];
    }

    const users = await User.find(filter).sort({ isActive: -1, name: 1 }).populate('managerId', 'name jobTitle department');
    res.json({ success: true, data: users });
  } catch (error) {
    next(error);
  }
};

// GET /api/users/:id
const getUserById = async (req, res, next) => {
  try {
    const user = await User.findById(req.params.id).populate('managerId', 'name jobTitle department');
    if (!user) {
      return res.status(404).json({ success: false, message: 'User not found' });
    }
    res.json({ success: true, data: user });
  } catch (error) {
    next(error);
  }
};

// PATCH /api/users/:id
const updateUser = async (req, res, next) => {
  try {
    const { name, phone, department, jobTitle, avatarUrl, role, managerId, isActive } = req.body;
    const isSelf = req.user._id.toString() === req.params.id;
    const isAdmin = req.user.role === 'admin';
    const isManager = req.user.role === 'manager';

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

    const updateData = { name, phone, department, jobTitle, avatarUrl };

    if (isAdmin) {
      if (role !== undefined) updateData.role = role;
      if (managerId !== undefined) updateData.managerId = managerId || null;
      if (isActive !== undefined) updateData.isActive = isActive;
    }
    // Manager cũng được khóa/mở tài khoản nhân viên (không đổi role)
    if (isManager && !isSelf) {
      if (managerId !== undefined) updateData.managerId = managerId || null;
      if (isActive !== undefined) updateData.isActive = isActive;
    }

    // Xóa các field undefined
    Object.keys(updateData).forEach(k => updateData[k] === undefined && delete updateData[k]);

    const user = await User.findByIdAndUpdate(
      req.params.id,
      updateData,
      { new: true, runValidators: true }
    ).populate('managerId', 'name jobTitle department');

    if (!user) {
      return res.status(404).json({ success: false, message: 'User not found' });
    }

    res.json({ success: true, data: user });
  } catch (error) {
    next(error);
  }
};

// DELETE /api/users/:id (soft delete)
const deleteUser = async (req, res, next) => {
  try {
    const user = await User.findByIdAndUpdate(req.params.id, { isActive: false }, { new: true });
    if (!user) {
      return res.status(404).json({ success: false, message: 'User not found' });
    }
    res.json({ success: true, message: 'User deactivated' });
  } catch (error) {
    next(error);
  }
};

module.exports = { getUsers, getUserById, updateUser, deleteUser };
