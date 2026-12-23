const mongoose=require('mongoose');
const schema=new mongoose.Schema({
 installationId:{type:String,required:true,index:true},siteUrl:{type:String,required:true,trim:true},siteName:{type:String,default:''},
 adminSlug:{type:String,required:true},platform:{type:String,enum:['wordpress'],default:'wordpress'},adminEmail:{type:String,required:true},
 credential:{iv:{type:String,required:true},tag:{type:String,required:true},data:{type:String,required:true}},
 connectionStatus:{type:String,enum:['unverified','connected','failed'],default:'unverified'},canEditPosts:{type:Boolean,default:false},lastCheckedAt:{type:Date,default:null}
},{timestamps:true});
schema.index({installationId:1,siteUrl:1},{unique:true});
module.exports={Portal:mongoose.model('Portal',schema)};
