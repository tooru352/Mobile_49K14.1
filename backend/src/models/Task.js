const mongoose = require('mongoose');

const taskSchema = new mongoose.Schema(
  {
    title: {
      type: String,
      required: [true, 'Task title is required'],
      trim: true,
    },
    description: {
      type: String,
      default: '',
    },
    department: {
      type: String,
      enum: ['Buồng phòng', 'Lễ tân', 'Kỹ thuật', 'Dịch vụ phòng', 'Bảo vệ', 'Nhà hàng', 'An ninh', 'Khác'],
      required: true,
    },
    assignee: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
    createdBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
    priority: {
      type: String,
      enum: ['Thấp', 'Trung bình', 'Cao', 'Khẩn cấp'],
      default: 'Thấp',
    },
    status: {
      type: String,
      enum: ['pending_acceptance', 'pending', 'in_progress', 'completed', 'cancelled', 'rejected'],
      default: 'pending_acceptance',
    },
    rejectionReason: {
      type: String,
      default: null,
    },
    acceptedAt: {
      type: Date,
      default: null,
    },
    progress: {
      type: Number,
      min: 0,
      max: 100,
      default: 0,
    },
    location: {
      type: String,
      default: '',
    },
    deadline: {
      type: Date,
      required: true,
    },
    completedAt: {
      type: Date,
      default: null,
    },
    confirmedBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
    },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Task', taskSchema);
