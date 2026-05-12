const Schedule = require('../models/Schedule');
const Notification = require('../models/Notification');

// Normalize a date string "YYYY-MM-DD" to Monday at UTC midnight
const toMonday = (dateInput) => {
  // Parse "YYYY-MM-DD" directly as UTC to avoid timezone shift
  let year, month, day;
  if (typeof dateInput === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(dateInput)) {
    [year, month, day] = dateInput.split('-').map(Number);
  } else {
    const d = new Date(dateInput);
    year = d.getUTCFullYear();
    month = d.getUTCMonth() + 1;
    day = d.getUTCDate();
  }
  // Build UTC date
  const d = new Date(Date.UTC(year, month - 1, day));
  const dow = d.getUTCDay(); // 0=Sun, 1=Mon...
  const diff = day - dow + (dow === 0 ? -6 : 1);
  return new Date(Date.UTC(year, month - 1, diff));
};

// GET /api/schedules
const getSchedules = async (req, res, next) => {
  try {
    const schedules = await Schedule.find()
      .populate('createdBy', 'name')
      .populate('shifts.employee', 'name avatarUrl department jobTitle')
      .sort({ weekStart: -1 });

    res.json({ success: true, data: schedules });
  } catch (error) {
    next(error);
  }
};

// GET /api/schedules/:weekStart  (e.g. 2026-04-14)
const getScheduleByWeek = async (req, res, next) => {
  try {
    const weekStart = toMonday(req.params.weekStart);
    const schedule = await Schedule.findOne({ weekStart })
      .populate('createdBy', 'name')
      .populate('shifts.employee', 'name avatarUrl department jobTitle');

    if (!schedule) {
      return res.status(404).json({ success: false, message: 'No schedule for this week' });
    }
    res.json({ success: true, data: schedule });
  } catch (error) {
    next(error);
  }
};

// POST /api/schedules
const createSchedule = async (req, res, next) => {
  try {
    const { weekStart, shifts } = req.body;
    const monday = toMonday(weekStart);

    const existing = await Schedule.findOne({ weekStart: monday });
    if (existing) {
      return res.status(400).json({ success: false, message: 'Schedule for this week already exists' });
    }

    const schedule = await Schedule.create({
      weekStart: monday,
      createdBy: req.user._id,
      shifts,
    });

    // Notify all assigned employees
    const employeeIds = [...new Set(shifts.map((s) => s.employee.toString()))];
    for (const empId of employeeIds) {
      if (empId !== req.user._id.toString()) {
        await Notification.create({
          recipient: empId,
          sender: req.user._id,
          type: 'schedule_created',
          message: `${req.user.name} đã tạo lịch làm việc tuần mới`,
          refModel: 'Schedule',
          refId: schedule._id,
        });
      }
    }

    await schedule.populate('shifts.employee', 'name avatarUrl department');
    res.status(201).json({ success: true, data: schedule });
  } catch (error) {
    next(error);
  }
};

// PATCH /api/schedules/:weekStart
const updateSchedule = async (req, res, next) => {
  try {
    const weekStart = toMonday(req.params.weekStart);
    const schedule = await Schedule.findOne({ weekStart });

    if (!schedule) {
      return res.status(404).json({ success: false, message: 'Schedule not found' });
    }

    schedule.shifts = req.body.shifts;
    await schedule.save();
    await schedule.populate('shifts.employee', 'name avatarUrl department');

    res.json({ success: true, data: schedule });
  } catch (error) {
    next(error);
  }
};

// DELETE /api/schedules/:weekStart
const deleteSchedule = async (req, res, next) => {
  try {
    const weekStart = toMonday(req.params.weekStart);
    const schedule = await Schedule.findOneAndDelete({ weekStart });

    if (!schedule) {
      return res.status(404).json({ success: false, message: 'Schedule not found' });
    }

    res.json({ success: true, message: 'Schedule deleted' });
  } catch (error) {
    next(error);
  }
};

module.exports = { getSchedules, getScheduleByWeek, createSchedule, updateSchedule, deleteSchedule };
