const express = require('express');
const router = express.Router();
const { protect } = require('../middleware/auth.middleware');
const Call = require('../models/Call');

// Bắt đầu cuộc gọi
router.post('/start', protect, async (req, res, next) => {
  try {
    const { calleeId } = req.body;
    // Hủy cuộc gọi cũ nếu còn
    await Call.updateMany(
      { caller: req.user._id, status: 'ringing' },
      { status: 'missed' }
    );
    const call = await Call.create({
      caller: req.user._id,
      callee: calleeId,
      status: 'ringing',
    });
    await call.populate('caller', 'name avatarUrl');
    res.status(201).json({ success: true, data: call });
  } catch (error) { next(error); }
});

// Kiểm tra cuộc gọi đến (bên nhận poll)
router.get('/incoming', protect, async (req, res, next) => {
  try {
    const call = await Call.findOne({
      callee: req.user._id,
      status: 'ringing',
      createdAt: { $gte: new Date(Date.now() - 30000) }, // trong 30 giây
    }).populate('caller', 'name avatarUrl');
    res.json({ success: true, data: call });
  } catch (error) { next(error); }
});

// Chấp nhận cuộc gọi
router.patch('/:id/accept', protect, async (req, res, next) => {
  try {
    const call = await Call.findByIdAndUpdate(req.params.id,
      { status: 'accepted', startedAt: new Date() }, { new: true });
    res.json({ success: true, data: call });
  } catch (error) { next(error); }
});

// Từ chối / kết thúc cuộc gọi
router.patch('/:id/end', protect, async (req, res, next) => {
  try {
    const { status = 'ended' } = req.body;
    const call = await Call.findByIdAndUpdate(req.params.id,
      { status, endedAt: new Date() }, { new: true });
    res.json({ success: true, data: call });
  } catch (error) { next(error); }
});

// Kiểm tra trạng thái cuộc gọi (bên gọi poll)
router.get('/:id/status', protect, async (req, res, next) => {
  try {
    const call = await Call.findById(req.params.id);
    res.json({ success: true, data: call });
  } catch (error) { next(error); }
});

module.exports = router;
