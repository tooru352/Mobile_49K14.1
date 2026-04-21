require('dotenv').config();
const app = require('./app');
const connectDB = require('./database/connection');

const PORT = process.env.PORT || 3000;

connectDB().then(() => {
  app.listen(PORT, () => {
    console.log(`🚀 FourPoint Hotel API running on port ${PORT}`);
    console.log(`📖 Environment: ${process.env.NODE_ENV || 'development'}`);
  });
});
