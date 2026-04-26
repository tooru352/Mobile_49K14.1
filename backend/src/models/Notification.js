const mongoose = require('mongoose');

const notificationSchema = new mongoose.Schema(
  {
    recipient: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
    sender: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null, // null = system notification
    },
    type: {
      type: String,
      enum: ['like_post', 'comment_post', 'share_post', 'mention', 'like_comment', 'task_assigned', 'task_accepted', 'task_rejected', 'task_completed', 'schedule_created', 'system'],
      required: true,
    },
    message: {
      type: String,
      required: true,
    },
    // Reference to the related resource
    refModel: {
      type: String,
      enum: ['Post', 'Comment', 'Task', 'Schedule', null],
      default: null,
    },
    refId: {
      type: mongoose.Schema.Types.ObjectId,
      default: null,
    },
    isRead: {
      type: Boolean,
      default: false,
    },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Notification', notificationSchema);
