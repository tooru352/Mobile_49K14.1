const mongoose = require('mongoose');

const messageSchema = new mongoose.Schema(
  {
    conversation: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Conversation',
      required: true,
    },
    sender: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
    content: {
      type: String,
      default: '',
    },
    type: {
      type: String,
      enum: ['text', 'image', 'post_share'],
      default: 'text',
    },
    // Dữ liệu bài viết khi type = 'post_share'
    postData: {
      postId: { type: String, default: null },
      content: { type: String, default: '' },
      authorName: { type: String, default: '' },
      authorAvatar: { type: String, default: null },
      imagePath: { type: String, default: null },
    },
    // 'normal' | 'recalled' | 'deleted_for_me'
    status: {
      type: String,
      enum: ['normal', 'recalled'],
      default: 'normal',
    },
    isEdited: {
      type: Boolean,
      default: false,
    },
    // Users who deleted this message for themselves only
    deletedFor: [
      {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'User',
      },
    ],
    // Read receipts
    readBy: [
      {
        user: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
        readAt: { type: Date, default: Date.now },
      },
    ],
  },
  { timestamps: true }
);

module.exports = mongoose.model('Message', messageSchema);
