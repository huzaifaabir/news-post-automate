const mongoose=require('mongoose');
const portalSchema=new mongoose.Schema({
  installationId:{type:String,required:true,index:true},scopeVersion:{type:Number,default:2},
  siteUrl:{type:String,required:true,trim:true},siteName:{type:String,default:''},adminSlug:{type:String,required:true},
  platform:{type:String,enum:['wordpress','nodejs','reactjs'],default:'wordpress'},
  adminEmail:{type:String,required:true},adminEmailLower:{type:String,required:true,lowercase:true},
  credential:{iv:{type:String,required:true},tag:{type:String,required:true},data:{type:String,required:true}},
  connectionStatus:{type:String,enum:['unverified','connected','failed'],default:'unverified'},notificationSecretHash:{type:String,default:''},notificationSecret:{iv:String,tag:String,data:String},
  canEditPosts:{type:Boolean,default:false},canPublishPosts:{type:Boolean,default:false},canUploadFiles:{type:Boolean,default:false},roles:{type:[String],default:[]},lastCheckedAt:{type:Date,default:null}
},{timestamps:true});
portalSchema.index({installationId:1,siteUrl:1,adminEmailLower:1,scopeVersion:1},{unique:true,partialFilterExpression:{scopeVersion:2}});
const postSchema=new mongoose.Schema({
  installationId:{type:String,required:true,index:true},portalId:{type:mongoose.Schema.Types.ObjectId,ref:'Portal',required:true,index:true},
  wpPostId:{type:String,required:true},title:{type:String,required:true},status:{type:String,enum:['pending','publish','draft','future','private'],required:true},
  url:{type:String,default:''},categoryId:{type:Number,default:null},categoryName:{type:String,default:''},
  hasImage:{type:Boolean,default:false},imageWarning:{type:String,default:''},publishedAt:{type:Date,default:null}
},{timestamps:true});
postSchema.index({portalId:1,wpPostId:1},{unique:true});
const deviceTokenSchema=new mongoose.Schema({siteUrl:{type:String,required:true,index:true},wpUserId:{type:Number,required:true,index:true},installationId:{type:String,required:true,index:true},portalId:{type:mongoose.Schema.Types.ObjectId,ref:'Portal',required:true},token:{type:String,required:true,unique:true},roles:{type:[String],default:[]},canApprove:{type:Boolean,default:false,index:true},updatedAt:{type:Date,default:Date.now}},{timestamps:true});
module.exports={Portal:mongoose.model('Portal',portalSchema),PublishedPost:mongoose.model('PublishedPost',postSchema),DeviceToken:mongoose.model('DeviceToken',deviceTokenSchema)};
