const express = require('express');
const router = express.Router();
const {
  getSchedules, getScheduleByWeek, createSchedule, updateSchedule, deleteSchedule,
} = require('../controllers/schedule.controller');
const { protect, requireManager } = require('../middleware/auth.middleware');

router.get('/', protect, getSchedules);
router.get('/:weekStart', protect, getScheduleByWeek);
router.post('/', protect, requireManager, createSchedule);
router.patch('/:weekStart', protect, requireManager, updateSchedule);
router.delete('/:weekStart', protect, requireManager, deleteSchedule);

module.exports = router;
