require('dotenv').config({ path: require('path').join(__dirname, '../../.env') });
const Task = require('../models/Task');
const connectDB = require('./connection');

const fixCompletedTasks = async () => {
  await connectDB();

  // Tìm tất cả tasks có progress = 100 nhưng status không phải 'completed'
  const tasksToFix = await Task.find({
    progress: { $gte: 100 },
    status: { $ne: 'completed' }
  });

  console.log(`Found ${tasksToFix.length} tasks with 100% progress but not completed`);

  for (const task of tasksToFix) {
    task.status = 'completed';
    task.progress = 100;
    if (!task.completedAt) {
      task.completedAt = new Date();
    }
    await task.save();
    console.log(`✅ Fixed task: ${task.title}`);
  }

  console.log(`\n✅ Fixed ${tasksToFix.length} tasks`);
  process.exit(0);
};

fixCompletedTasks().catch((err) => {
  console.error('❌ Error:', err);
  process.exit(1);
});
