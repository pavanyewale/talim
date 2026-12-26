// Writes both bodies into the app.
const fs=require('fs'),O=__dirname+'/.cache/out/',out={};
for(const[k,g]of[['m','male'],['f','female']]){out[k]=JSON.parse(fs.readFileSync(O+g+'.json'));out[k].d='data:image/png;base64,'+fs.readFileSync(O+g+'.png').toString('base64')}
fs.writeFileSync(__dirname+'/../../assets/talim-3d/body-data.js','window.GYMBODY='+JSON.stringify(out)+';\n');
