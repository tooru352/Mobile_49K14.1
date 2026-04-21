const mongoose = require('mongoose');

// Each document = one week's schedule for the whole hotel
const scheduleSchema = new mongoose.Schema(
  {
    // Monday of the week (normalized to midnight)
    weekStart: {
      type: Date,
      required: true,
      unique: true,
    },
    createdBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
    // Array of per-employee shift assignments
    // shifts[i] = { employee, days: [shift_mon, shift_tue, ..., shift_sun] }
    shifts: [
      {
        employee: {
          type: mongoose.Schema.Types.ObjectId,
          ref: 'User',
          required: true,
        },
        // 7 elements, one per day (Mon–Sun). null = no shift assigned
        days: {
          type: [String],
          validate: {
            validator: (v) => v.length === 7,
            message: 'days must have exactly 7 entries (Mon–Sun)',
          },
        },
      },
    ],
  },
  { timestamps: true }
);

module.exports = mongoose.model('Schedule', scheduleSchema);
