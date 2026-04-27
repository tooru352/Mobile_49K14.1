const express = require('express');
const router = express.Router();
const {
  getConversations, createConversation, deleteConversation,
  getMessages, sendMessage, sendFileMessage,
  editMessage, recallMessage, deleteForMe,
} = require('../controllers/chat.controller');
const { protect } = require('../middleware/auth.middleware');
const upload = require('../middleware/upload.middleware');

router.get('/conversations', protect, getConversations);
router.post('/conversations', protect, createConversation);
router.delete('/conversations/:id', protect, deleteConversation);
router.get('/conversations/:id/messages', protect, getMessages);
router.post('/conversations/:id/messages', protect, sendMessage);
router.post('/conversations/:id/messages/file', protect, upload.uploadChat.single('file'), sendFileMessage);
router.patch('/messages/:id', protect, editMessage);
router.delete('/messages/:id', protect, recallMessage);
router.post('/messages/:id/delete-for-me', protect, deleteForMe);

module.exports = router;
