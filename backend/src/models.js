const mongoose=require('mongoose');

const userSchema=new mongoose.Schema({
  email:{type:String,required:true,trim:true,lowercase:true,unique:true,index:true},
  passwordHash:{type:String,required:true},
  createdAt:{type:Date,default:Date.now}
},{timestamps:true});

const portalSchema=new mongoose.Schema({
  userId:{type:mongoose.Schema.Types.ObjectId,ref:'User',index:true},
  installationId:{type:String,index:true,sparse:true},
  siteUrl:{type:String,required:true,trim:true},
  siteName:{type:String,default:''},
  adminSlug:{type:String,required:true},
  platform:{type:String,enum:['wordpress'],default:'wordpress'},
  adminEmail:{type:String,required:true},
  adminEmailLower:{type:String,required:true,lowercase:true},
  credential:{iv:{type:String,required:true},tag:{type:String,required:true},data:{type:String,required:true}},
  connectionStatus:{type:String,enum:['unverified','connected','failed'],default:'unverified'},
  canEditPosts:{type:Boolean,default:false},
  lastCheckedAt:{type:Date,default:null}
},{timestamps:true});
portalSchema.index(
  {userId:1,siteUrl:1,adminEmailLower:1},
  {unique:true,partialFilterExpression:{userId:{$exists:true}}}
);

module.exports={User:mongoose.model('User',userSchema),Portal:mongoose.model('Portal',portalSchema)};
