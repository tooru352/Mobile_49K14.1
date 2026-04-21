const express = require('express');
const router = express.Router();
const {
  getConversations, createConversation, getMessages, sendMessage,
  editMessage, recallMessage, deleteForMe,
} = require('../controllers/chat.controller');
const { protect } = require('../middleware/auth.middleware');

router.get('/conversations', protect, getConversations);
router.post('/conversations', protect, createConversation);
router.get('/conversations/:id/messages', protect, getMessages);
router.post('/conversations/:id/messages', protect, sendMessage);
router.patch('/messages/:id', protect, editMessage);
router.delete('/messages/:id', protect, recallMessage);
router.post('/messages/:id/delete-for-me', protect, deleteForMe);

module.exports = router;
