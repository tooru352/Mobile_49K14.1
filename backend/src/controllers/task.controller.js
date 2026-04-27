const Task = require('../models/Task');
const Notification = require('../models/Notification');
const { sendNotificationToUser, sendTaskAssignedNotification } = require('../services/socket.service');

// GET /api/tasks/pending-acceptance - Get tasks pending staff acceptance
const getPendingAcceptanceTasks = async (req, res, next) => {
  try {
    const tasks = await Task.find({
      assignee: req.user._id,
      status: 'pending_acceptance',
    })
      .populate('assignee', 'name avatarUrl department')
      .populate('createdBy', 'name avatarUrl')
      .sort({ createdAt: -1 });

    res.json({ success: true, data: tasks });
  } catch (error) {
    next(error);
  }
};

// GET /api/tasks
const getTasks = async (req, res, next) => {
  try {
    const { status, priority, department, assignee, search, page = 1, limit = 20 } = req.query;
    const filter = {};

    if (status) filter.status = status;
    if (priority) filter.priority = priority;
    if (department) filter.department = department;
    if (assignee) filter.assignee = assignee;
    if (search) {
      filter.$or = [
        { title: { $regex: search, $options: 'i' } },
        { description: { $regex: search, $options: 'i' } },
      ];
    }

    // Staff only sees accepted tasks (not pending_acceptance or rejected)
    // Manager/Admin sees all tasks EXCEPT rejected
    const userRole = req.user.role;
    if (userRole === 'staff') {
      filter.assignee = req.user._id;
      filter.status = { $nin: ['pending_acceptance', 'rejected'] };
    } else {
      // Manager/Admin: Hide rejected tasks
      filter.status = { $ne: 'rejected' };
    }

    const skip = (page - 1) * limit;
    const [tasks, total] = await Promise.all([
      Task.find(filter)
        .populate('assignee', 'name avatarUrl department')
        .populate('createdBy', 'name')
        .populate('confirmedBy', 'name')
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(Number(limit)),
      Task.countDocuments(filter),
    ]);

    // Stats - different for staff and manager
    let stats;
    if (userRole === 'staff') {
      const [inProgress, completed] = await Promise.all([
        Task.countDocuments({ assignee: req.user._id, status: 'in_progress' }),
        Task.countDocuments({ assignee: req.user._id, status: 'completed' }),
      ]);
      
      console.log('═══════════════════════════════════════');
      console.log('📊 STAFF STATS DEBUG');
      console.log('═══════════════════════════════════════');
      console.log('User:', req.user.name);
      console.log('In Progress:', inProgress);
      console.log('Completed:', completed);
      
      // Debug: Check tasks with 100% progress
      const tasksWithFullProgress = await Task.find({
        assignee: req.user._id,
        progress: { $gte: 100 }
      }).select('title progress status');
      
      console.log('\n🔍 Tasks with 100% progress:');
      for (const t of tasksWithFullProgress) {
        console.log(`  - ${t.title}: progress=${t.progress}%, status=${t.status}`);
      }
      console.log('═══════════════════════════════════════\n');
      
      stats = { inProgress, completed };
    } else {
      // Manager stats: Exclude rejected tasks
      // "Đang thực hiện" bao gồm: pending_acceptance, pending, in_progress
      const [totalCount, inProgress, completed, urgent] = await Promise.all([
        Task.countDocuments({ status: { $ne: 'rejected' } }),
        Task.countDocuments({ status: { $in: ['pending_acceptance', 'pending', 'in_progress'] } }),
        Task.countDocuments({ status: 'completed' }),
        Task.countDocuments({ priority: 'Khẩn cấp', status: { $nin: ['completed', 'rejected'] } }),
      ]);
      
      console.log('═══════════════════════════════════════');
      console.log('📊 MANAGER STATS DEBUG');
      console.log('═══════════════════════════════════════');
      console.log('User:', req.user.name);
      console.log('Total:', totalCount);
      console.log('In Progress (pending_acceptance + pending + in_progress):', inProgress);
      console.log('Completed:', completed);
      console.log('Urgent:', urgent);
      
      // Debug: Check all task statuses
      const allTasks = await Task.find({ status: { $ne: 'rejected' } })
        .select('title status progress');
      
      console.log('\n🔍 All tasks:');
      const statusCount = {};
      for (const t of allTasks) {
        console.log(`  - ${t.title}: status=${t.status}, progress=${t.progress}%`);
        statusCount[t.status] = (statusCount[t.status] || 0) + 1;
      }
      console.log('\n📊 Status breakdown:', statusCount);
      console.log('═══════════════════════════════════════\n');
      
      stats = { total: totalCount, inProgress, completed, urgent };
    }

    res.json({
      success: true,
      data: tasks,
      stats,
      pagination: { total, page: Number(page), limit: Number(limit), pages: Math.ceil(total / limit) },
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/tasks/:id
const getTaskById = async (req, res, next) => {
  try {
    const task = await Task.findById(req.params.id)
      .populate('assignee', 'name avatarUrl department jobTitle')
      .populate('createdBy', 'name')
      .populate('confirmedBy', 'name');

    if (!task) {
      return res.status(404).json({ success: false, message: 'Task not found' });
    }
    res.json({ success: true, data: task });
  } catch (error) {
    next(error);
  }
};

// POST /api/tasks
const createTask = async (req, res, next) => {
  try {
    const { title, description, department, assignee, priority, deadline, location } = req.body;

    const task = await Task.create({
      title,
      description,
      department,
      assignee,
      priority,
      deadline,
      location,
      createdBy: req.user._id,
      status: 'pending_acceptance', // Staff needs to accept first
    });

    // Notify assignee
    if (assignee !== req.user._id.toString()) {
      const notification = await Notification.create({
        recipient: assignee,
        sender: req.user._id,
        type: 'task_assigned',
        message: `${req.user.name} đã giao cho bạn công việc: "${title}"`,
        refModel: 'Task',
        refId: task._id,
      });

      // Send real-time notification via Socket.IO
      await notification.populate('sender', 'name avatarUrl');
      sendNotificationToUser(assignee, {
        _id: notification._id,
        type: notification.type,
        message: notification.message,
        sender: notification.sender,
        refModel: notification.refModel,
        refId: notification.refId,
        isRead: false,
        createdAt: notification.createdAt,
      });

      // Send task details via Socket.IO
      sendTaskAssignedNotification(assignee, {
        taskId: task._id,
        title: task.title,
        description: task.description,
        priority: task.priority,
        deadline: task.deadline,
        department: task.department,
        assignedBy: {
          _id: req.user._id,
          name: req.user.name,
          avatarUrl: req.user.avatarUrl,
        },
      });
    }

    await task.populate('assignee', 'name avatarUrl department');
    res.status(201).json({ success: true, data: task });
  } catch (error) {
    next(error);
  }
};

// PATCH /api/tasks/:id
const updateTask = async (req, res, next) => {
  try {
    const task = await Task.findById(req.params.id);
    if (!task) {
      return res.status(404).json({ success: false, message: 'Task not found' });
    }

    const { title, description, department, assignee, priority, deadline, location, status, progress } = req.body;

    if (title !== undefined) task.title = title;
    if (description !== undefined) task.description = description;
    if (department !== undefined) task.department = department;
    if (assignee !== undefined) task.assignee = assignee;
    if (priority !== undefined) task.priority = priority;
    if (deadline !== undefined) task.deadline = deadline;
    if (location !== undefined) task.location = location;
    if (status !== undefined) task.status = status;
    if (progress !== undefined) {
      task.progress = progress;
      // Tự động chuyển sang completed khi progress = 100
      if (progress >= 100 && task.status !== 'completed') {
        task.status = 'completed';
        task.progress = 100;
        task.completedAt = new Date();
        task.confirmedBy = req.user._id;
        
        console.log(`✅ Auto-completed task: ${task.title} (progress: ${progress}%)`);
      }
    }

    await task.save();
    await task.populate('assignee', 'name avatarUrl department');

    res.json({ success: true, data: task });
  } catch (error) {
    next(error);
  }
};

// POST /api/tasks/:id/complete
const completeTask = async (req, res, next) => {
  try {
    const task = await Task.findById(req.params.id);
    if (!task) {
      return res.status(404).json({ success: false, message: 'Task not found' });
    }

    task.status = 'completed';
    task.progress = 100;
    task.completedAt = new Date();
    task.confirmedBy = req.user._id;
    await task.save();

    // Notify task creator
    if (task.createdBy.toString() !== req.user._id.toString()) {
      const notification = await Notification.create({
        recipient: task.createdBy,
        sender: req.user._id,
        type: 'task_completed',
        message: `${req.user.name} đã hoàn thành công việc: "${task.title}"`,
        refModel: 'Task',
        refId: task._id,
      });

      // Send real-time notification via Socket.IO
      await notification.populate('sender', 'name avatarUrl');
      sendNotificationToUser(task.createdBy, {
        _id: notification._id,
        type: notification.type,
        message: notification.message,
        sender: notification.sender,
        refModel: notification.refModel,
        refId: notification.refId,
        isRead: false,
        createdAt: notification.createdAt,
      });
    }

    res.json({ success: true, data: task });
  } catch (error) {
    next(error);
  }
};

// DELETE /api/tasks/:id
const deleteTask = async (req, res, next) => {
  try {
    const task = await Task.findByIdAndDelete(req.params.id);
    if (!task) {
      return res.status(404).json({ success: false, message: 'Task not found' });
    }
    res.json({ success: true, message: 'Task deleted' });
  } catch (error) {
    next(error);
  }
};

// POST /api/tasks/:id/accept - Staff accepts task
const acceptTask = async (req, res, next) => {
  try {
    const task = await Task.findById(req.params.id);
    if (!task) {
      return res.status(404).json({ success: false, message: 'Task not found' });
    }

    // Check if user is the assignee
    if (task.assignee.toString() !== req.user._id.toString()) {
      return res.status(403).json({ success: false, message: 'You are not assigned to this task' });
    }

    if (task.status !== 'pending_acceptance') {
      return res.status(400).json({ success: false, message: 'Task is not pending acceptance' });
    }

    task.status = 'in_progress';
    task.acceptedAt = new Date();
    await task.save();

    // Notify manager
    const notification = await Notification.create({
      recipient: task.createdBy,
      sender: req.user._id,
      type: 'task_accepted',
      message: `${req.user.name} đã chấp nhận công việc: "${task.title}"`,
      refModel: 'Task',
      refId: task._id,
    });

    // Send real-time notification via Socket.IO
    await notification.populate('sender', 'name avatarUrl');
    sendNotificationToUser(task.createdBy, {
      _id: notification._id,
      type: notification.type,
      message: notification.message,
      sender: notification.sender,
      refModel: notification.refModel,
      refId: notification.refId,
      isRead: false,
      createdAt: notification.createdAt,
    });

    await task.populate('assignee', 'name avatarUrl department');
    res.json({ success: true, data: task, message: 'Task accepted successfully' });
  } catch (error) {
    next(error);
  }
};

// POST /api/tasks/:id/reject - Staff rejects task
const rejectTask = async (req, res, next) => {
  try {
    const { reason } = req.body;
    
    if (!reason || reason.trim() === '') {
      return res.status(400).json({ success: false, message: 'Rejection reason is required' });
    }

    const task = await Task.findById(req.params.id);
    if (!task) {
      return res.status(404).json({ success: false, message: 'Task not found' });
    }

    // Check if user is the assignee
    if (task.assignee.toString() !== req.user._id.toString()) {
      return res.status(403).json({ success: false, message: 'You are not assigned to this task' });
    }

    if (task.status !== 'pending_acceptance') {
      return res.status(400).json({ success: false, message: 'Task is not pending acceptance' });
    }

    task.status = 'rejected';
    task.rejectionReason = reason;
    await task.save();

    // Notify manager
    const notification = await Notification.create({
      recipient: task.createdBy,
      sender: req.user._id,
      type: 'task_rejected',
      message: `${req.user.name} đã từ chối công việc: "${task.title}". Lý do: ${reason}`,
      refModel: 'Task',
      refId: task._id,
    });

    // Send real-time notification via Socket.IO
    await notification.populate('sender', 'name avatarUrl');
    sendNotificationToUser(task.createdBy, {
      _id: notification._id,
      type: notification.type,
      message: notification.message,
      sender: notification.sender,
      refModel: notification.refModel,
      refId: notification.refId,
      isRead: false,
      createdAt: notification.createdAt,
    });

    await task.populate('assignee', 'name avatarUrl department');
    res.json({ success: true, data: task, message: 'Task rejected successfully' });
  } catch (error) {
    next(error);
  }
};

module.exports = { getTasks, getTaskById, createTask, updateTask, completeTask, deleteTask, acceptTask, rejectTask, getPendingAcceptanceTasks };
