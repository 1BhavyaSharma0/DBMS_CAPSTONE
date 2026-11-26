const router=require('express').Router(); const bcrypt=require('bcryptjs'); const jwt=require('jsonwebtoken'); const db=require('../config/db');
const tokenFor=u=>jwt.sign({id:u.user_id,email:u.email,name:u.full_name},process.env.JWT_SECRET,{expiresIn:'7d'});
router.post('/register',async(req,res)=>{try{
 const {fullName,email,password,phone}=req.body;
 if(!fullName?.trim()||!email?.trim()||!password) return res.status(400).json({message:'Name, email and password are required.'});
 if(password.length<8) return res.status(400).json({message:'Password must contain at least 8 characters.'});
 const [exists]=await db.execute('SELECT user_id FROM users WHERE email=?',[email.trim().toLowerCase()]); if(exists.length) return res.status(409).json({message:'An account with this email already exists.'});
 const hash=await bcrypt.hash(password,12); const conn=await db.getConnection();
 try{await conn.beginTransaction(); const [r]=await conn.execute('INSERT INTO users(full_name,email,password_hash,phone) VALUES(?,?,?,?)',[fullName.trim(),email.trim().toLowerCase(),hash,phone||null]); await conn.execute('INSERT INTO financial_profiles(user_id) VALUES(?)',[r.insertId]); await conn.commit(); const user={user_id:r.insertId,full_name:fullName.trim(),email:email.trim().toLowerCase()}; res.status(201).json({token:tokenFor(user),user:{id:user.user_id,name:user.full_name,email:user.email}});}catch(e){await conn.rollback();throw e;}finally{conn.release();}
 }catch(e){console.error(e);res.status(500).json({message:'Could not create your account.'});}});
router.post('/login',async(req,res)=>{try{const email=(req.body.email||'').trim().toLowerCase(),password=req.body.password||''; const [rows]=await db.execute('SELECT user_id,full_name,email,password_hash FROM users WHERE email=?',[email]); if(!rows.length||!(await bcrypt.compare(password,rows[0].password_hash))) return res.status(401).json({message:'Incorrect email or password.'}); const u=rows[0]; res.json({token:tokenFor(u),user:{id:u.user_id,name:u.full_name,email:u.email}});}catch(e){console.error(e);res.status(500).json({message:'Unable to sign in.'});}});
module.exports=router;
