const mongoose=require('mongoose');
const portalSchema=new mongoose.Schema({
  installationId:{type:String,required:true,index:true},
  scopeVersion:{type:Number,default:2},
  siteUrl:{type:String,required:true,trim:true},
  siteName:{type:String,default:''},
  adminSlug:{type:String,required:true},
  platform:{type:String,enum:['wordpress','nodejs','reactjs'],default:'wordpress'},
  adminEmail:{type:String,required:true},
  adminEmailLower:{type:String,required:true,lowercase:true},
  credential:{iv:{type:String,required:true},tag:{type:String,required:true},data:{type:String,required:true}},
  connectionStatus:{type:String,enum:['unverified','connected','failed'],default:'unverified'},
  canEditPosts:{type:Boolean,default:false},
  lastCheckedAt:{type:Date,default:null}
},{timestamps:true});
portalSchema.index(
  {installationId:1,adminEmailLower:1,scopeVersion:1},
  {unique:true,partialFilterExpression:{scopeVersion:2}}
);
module.exports={Portal:mongoose.model('Portal',portalSchema)};
