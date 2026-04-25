const Task = require('../models/Task');
const Notification = require('../models/Notification');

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

    // Stats
    const [totalCount, inProgress, completed, urgent] = await Promise.all([
      Task.countDocuments(),
      Task.countDocuments({ status: 'in_progress' }),
      Task.countDocuments({ status: 'completed' }),
      Task.countDocuments({ priority: 'Khẩn cấp', status: { $ne: 'completed' } }),
    ]);

    res.json({
      success: true,
      data: tasks,
      stats: { total: totalCount, inProgress, completed, urgent },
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
      status: 'in_progress',
    });

    // Notify assignee
    if (assignee !== req.user._id.toString()) {
      await Notification.create({
        recipient: assignee,
        sender: req.user._id,
        type: 'task_assigned',
        message: `${req.user.name} đã giao cho bạn công việc: "${title}"`,
        refModel: 'Task',
        refId: task._id,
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
    if (progress !== undefined) task.progress = progress;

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
      await Notification.create({
        recipient: task.createdBy,
        sender: req.user._id,
        type: 'task_completed',
        message: `${req.user.name} đã hoàn thành công việc: "${task.title}"`,
        refModel: 'Task',
        refId: task._id,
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

module.exports = { getTasks, getTaskById, createTask, updateTask, completeTask, deleteTask };
