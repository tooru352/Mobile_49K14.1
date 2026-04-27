const Conversation = require('../models/Conversation');
const Message = require('../models/Message');

// GET /api/chats/conversations
const getConversations = async (req, res, next) => {
  try {
    const conversations = await Conversation.find({
      participants: req.user._id,
    })
      .populate('participants', 'name avatarUrl isOnline lastSeen jobTitle')
      .populate({
        path: 'lastMessage',
        populate: { path: 'sender', select: 'name' },
      })
      .sort({ updatedAt: -1 });

    // Lọc bỏ duplicates cho 1-1 chats
    const seen = new Map();
    const unique = [];

    for (const conv of conversations) {
      // Group chats luôn giữ lại
      if (conv.isGroup) {
        unique.push(conv);
        continue;
      }

      // Tìm người còn lại trong conversation (không phải mình)
      const otherUser = conv.participants.find(
        p => p && p._id && p._id.toString() !== req.user._id.toString()
      );
      
      if (!otherUser) {
        // Nếu không tìm thấy user khác, bỏ qua conversation này
        continue;
      }
      
      const key = otherUser._id.toString();

      // Chỉ giữ conversation đầu tiên với mỗi user
      if (!seen.has(key)) {
        seen.set(key, true);
        unique.push(conv);
      }
      // Nếu đã có rồi thì bỏ qua (không thêm vào unique)
    }

    res.json({ success: true, data: unique });
  } catch (error) {
    next(error);
  }
};

// POST /api/chats/conversations
const createConversation = async (req, res, next) => {
  try {
    const { participantIds, isGroup, groupName } = req.body;

    // For 1-1 chat, check if conversation already exists
    if (!isGroup && participantIds.length === 1) {
      const existing = await Conversation.findOne({
        isGroup: false,
        participants: { $all: [req.user._id, participantIds[0]] },
      });
      if (existing) {
        return res.json({ success: true, data: existing });
      }
    }

    const participants = [req.user._id, ...participantIds];
    const conversation = await Conversation.create({
      participants,
      isGroup: isGroup || false,
      groupName: groupName || null,
      creatorId: req.user._id,
    });

    await conversation.populate('participants', 'name avatarUrl isOnline');
    res.status(201).json({ success: true, data: conversation });
  } catch (error) {
    next(error);
  }
};

// GET /api/chats/conversations/:id/messages
const getMessages = async (req, res, next) => {
  try {
    const { page = 1, limit = 50 } = req.query;
    const skip = (page - 1) * limit;

    const conversation = await Conversation.findById(req.params.id);
    if (!conversation) {
      return res.status(404).json({ success: false, message: 'Conversation not found' });
    }

    if (!conversation.participants.includes(req.user._id)) {
      return res.status(403).json({ success: false, message: 'Not authorized' });
    }

    const messages = await Message.find({
      conversation: req.params.id,
      deletedFor: { $ne: req.user._id },
    })
      .populate('sender', 'name avatarUrl')
      .sort({ createdAt: -1 })
      .skip(skip)
      .limit(Number(limit));

    // Đánh dấu đã đọc khi lấy tin nhắn
    if (conversation.unreadCounts && conversation.unreadCounts.get(req.user._id.toString())) {
      conversation.unreadCounts.set(req.user._id.toString(), 0);
      await conversation.save();
    }

    res.json({ success: true, data: messages.reverse() });
  } catch (error) {
    next(error);
  }
};

// POST /api/chats/conversations/:id/messages
const sendMessage = async (req, res, next) => {
  try {
    const { content, type = 'text', postData } = req.body;

    const conversation = await Conversation.findById(req.params.id);
    if (!conversation) {
      return res.status(404).json({ success: false, message: 'Conversation not found' });
    }

    if (!conversation.participants.includes(req.user._id)) {
      return res.status(403).json({ success: false, message: 'Not authorized' });
    }

    const messageData = {
      conversation: req.params.id,
      sender: req.user._id,
      content: content || '',
      type,
    };

    // Nếu là chia sẻ bài viết, lưu thêm postData
    if (type === 'post_share' && postData) {
      messageData.postData = postData;
    }

    const message = await Message.create(messageData);

    // Update conversation's lastMessage
    conversation.lastMessage = message._id;
    
    // Tăng unreadCount cho tất cả participants (trừ người gửi)
    conversation.participants.forEach((participantId) => {
      if (participantId.toString() !== req.user._id.toString()) {
        const currentCount = conversation.unreadCounts.get(participantId.toString()) || 0;
        conversation.unreadCounts.set(participantId.toString(), currentCount + 1);
      }
    });
    
    await conversation.save();

    await message.populate('sender', 'name avatarUrl');
    
    // Emit Socket.IO event cho tất cả participants (trừ người gửi)
    const io = req.app.get('io');
    if (io) {
      conversation.participants.forEach((participantId) => {
        if (participantId.toString() !== req.user._id.toString()) {
          io.to(`user:${participantId}`).emit('new_message', {
            conversationId: conversation._id,
            message: message,
          });
        }
      });
    }
    
    res.status(201).json({ success: true, data: message });
  } catch (error) {
    next(error);
  }
};

// PATCH /api/chats/messages/:id
const editMessage = async (req, res, next) => {
  try {
    const message = await Message.findById(req.params.id);
    if (!message) {
      return res.status(404).json({ success: false, message: 'Message not found' });
    }

    if (message.sender.toString() !== req.user._id.toString()) {
      return res.status(403).json({ success: false, message: 'Not authorized' });
    }

    message.content = req.body.content;
    message.isEdited = true;
    await message.save();

    res.json({ success: true, data: message });
  } catch (error) {
    next(error);
  }
};

// DELETE /api/chats/messages/:id (recall for everyone)
const recallMessage = async (req, res, next) => {
  try {
    const message = await Message.findById(req.params.id);
    if (!message) {
      return res.status(404).json({ success: false, message: 'Message not found' });
    }

    if (message.sender.toString() !== req.user._id.toString()) {
      return res.status(403).json({ success: false, message: 'Not authorized' });
    }

    message.status = 'recalled';
    message.content = 'Tin nhắn đã được thu hồi';
    await message.save();

    res.json({ success: true, message: 'Message recalled' });
  } catch (error) {
    next(error);
  }
};

// POST /api/chats/messages/:id/delete-for-me
const deleteForMe = async (req, res, next) => {
  try {
    const message = await Message.findById(req.params.id);
    if (!message) {
      return res.status(404).json({ success: false, message: 'Message not found' });
    }

    if (!message.deletedFor.includes(req.user._id)) {
      message.deletedFor.push(req.user._id);
      await message.save();
    }

    res.json({ success: true, message: 'Message deleted for you' });
  } catch (error) {
    next(error);
  }
};

// DELETE /api/chats/conversations/:id
const deleteConversation = async (req, res, next) => {
  try {
    const conversation = await Conversation.findById(req.params.id);
    if (!conversation) {
      return res.status(404).json({ success: false, message: 'Conversation not found' });
    }
    if (!conversation.participants.includes(req.user._id)) {
      return res.status(403).json({ success: false, message: 'Not authorized' });
    }
    // Xóa tất cả messages trong conversation
    await Message.deleteMany({ conversation: req.params.id });
    await Conversation.findByIdAndDelete(req.params.id);
    res.json({ success: true, message: 'Conversation deleted' });
  } catch (error) {
    next(error);
  }
};

// POST /api/chats/conversations/:id/messages/file
const sendFileMessage = async (req, res, next) => {
  try {
    if (!req.file) {
      return res.status(400).json({ success: false, message: 'No file uploaded' });
    }
    const conversation = await Conversation.findById(req.params.id);
    if (!conversation) {
      return res.status(404).json({ success: false, message: 'Conversation not found' });
    }
    if (!conversation.participants.includes(req.user._id)) {
      return res.status(403).json({ success: false, message: 'Not authorized' });
    }

    // Upload lên Cloudinary thay vì lưu local
    const { uploadToCloudinary } = require('../middleware/upload.middleware');
    const fileUrl = await uploadToCloudinary(req.file.buffer, 'fourpoint/chat');
    
    const isImage = /\.(jpg|jpeg|png|gif|webp)$/i.test(req.file.originalname);

    const message = await Message.create({
      conversation: req.params.id,
      sender: req.user._id,
      content: fileUrl,
      type: isImage ? 'image' : 'file',
    });

    conversation.lastMessage = message._id;
    
    // Tăng unreadCount cho tất cả participants (trừ người gửi)
    conversation.participants.forEach((participantId) => {
      if (participantId.toString() !== req.user._id.toString()) {
        const currentCount = conversation.unreadCounts.get(participantId.toString()) || 0;
        conversation.unreadCounts.set(participantId.toString(), currentCount + 1);
      }
    });
    
    await conversation.save();

    await message.populate('sender', 'name avatarUrl');
    
    // Emit Socket.IO event cho tất cả participants (trừ người gửi)
    const io = req.app.get('io');
    if (io) {
      conversation.participants.forEach((participantId) => {
        if (participantId.toString() !== req.user._id.toString()) {
          io.to(`user:${participantId}`).emit('new_message', {
            conversationId: conversation._id,
            message: message,
          });
        }
      });
    }
    
    console.log(`✅ File uploaded to Cloudinary: ${fileUrl}`);
    res.status(201).json({ success: true, data: message });
  } catch (error) {
    console.error('❌ Error uploading file:', error);
    next(error);
  }
};

module.exports = {
  getConversations,
  createConversation,
  deleteConversation,
  getMessages,
  sendMessage,
  sendFileMessage,
  editMessage,
  recallMessage,
  deleteForMe,
};
