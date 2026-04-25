const express = require('express');
const router = express.Router();
const {
  getTasks, getTaskById, createTask, updateTask, completeTask, deleteTask, acceptTask, rejectTask, getPendingAcceptanceTasks,
} = require('../controllers/task.controller');
const { protect, requireManager } = require('../middleware/auth.middleware');

router.get('/', protect, getTasks);
router.get('/pending-acceptance', protect, getPendingAcceptanceTasks);
router.get('/:id', protect, getTaskById);
router.post('/', protect, createTask);
router.patch('/:id', protect, updateTask);
router.post('/:id/complete', protect, completeTask);
router.post('/:id/accept', protect, acceptTask);
router.post('/:id/reject', protect, rejectTask);
router.delete('/:id', protect, requireManager, deleteTask);

module.exports = router;
