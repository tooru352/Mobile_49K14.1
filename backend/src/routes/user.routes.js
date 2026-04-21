const express = require('express');
const router = express.Router();
const { getUsers, getUserById, updateUser, deleteUser } = require('../controllers/user.controller');
const { protect, requireAdmin } = require('../middleware/auth.middleware');
const upload = require('../middleware/upload.middleware');

router.get('/', protect, getUsers);
router.get('/:id', protect, getUserById);
router.patch('/:id', protect, upload.single('avatar'), updateUser);
router.delete('/:id', protect, requireAdmin, deleteUser);

module.exports = router;
