require('dotenv').config();
const express=require('express'),cors=require('cors'),helmet=require('helmet'),db=require('./config/db');
const app=express();app.use(helmet({crossOriginResourcePolicy:false}));app.use(cors({origin:process.env.CLIENT_URL||'http://localhost:5173'}));app.use(express.json({limit:'1mb'}));
app.get('/api/health',async(req,res)=>{try{await db.query('SELECT 1');res.json({status:'ok',database:'connected'});}catch(e){res.status(503).json({status:'error',database:'disconnected',message:e.code||'Database connection failed'});}});
app.use('/api/auth',require('./routes/auth'));app.use('/api/profile',require('./routes/profile'));app.use('/api/categories',require('./routes/categories'));app.use('/api/transactions',require('./routes/transactions'));app.use('/api/budgets',require('./routes/budgets'));app.use('/api/goals',require('./routes/goals'));app.use('/api/dashboard',require('./routes/dashboard'));app.use('/api/insights',require('./routes/insights'));
app.use((err,req,res,next)=>{console.error(err);res.status(500).json({message:'Unexpected server error.'});});
const port=Number(process.env.PORT||5000);app.listen(port,()=>console.log(`SpendWise API running on http://localhost:${port}`));
