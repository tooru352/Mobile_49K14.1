const express = require('express');
const router = express.Router();
const {
  getTasks, getTaskById, createTask, updateTask, completeTask, deleteTask,
} = require('../controllers/task.controller');
const { protect, requireManager } = require('../middleware/auth.middleware');

router.get('/', protect, getTasks);
router.get('/:id', protect, getTaskById);
router.post('/', protect, requireManager, createTask);
router.patch('/:id', protect, updateTask);
router.post('/:id/complete', protect, completeTask);
router.delete('/:id', protect, requireManager, deleteTask);

module.exports = router;
