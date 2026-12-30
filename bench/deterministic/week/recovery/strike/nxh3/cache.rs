use shakmaty_syzygy::filesystem::{Filesystem, OsFilesystem, RandomAccessFile, ReadHint};
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex};
use std::io;
struct Cache { disk:OsFilesystem, left:Mutex<u64> }
struct Bytes(Vec<u8>);
impl Filesystem for Cache {
    fn regular_file_size(&self,path:&Path)->io::Result<u64>{self.disk.regular_file_size(path)}
    fn read_dir(&self,path:&Path)->io::Result<Vec<PathBuf>>{self.disk.read_dir(path)}
    fn open(&self,path:&Path)->io::Result<Box<dyn RandomAccessFile>>{
        let n=self.disk.regular_file_size(path)?;
        let mut left=self.left.lock().unwrap();
        if n > 20*1024*1024 || n > *left {return self.disk.open(path);}
        let data=std::fs::read(path)?;
        if data.len() as u64 != n {return Err(io::ErrorKind::InvalidData.into());}
        *left-=n;
        Ok(Box::new(Bytes(data)))
    }
}
impl RandomAccessFile for Bytes {
    fn read_at(&self,buf:&mut[u8],offset:u64,_:ReadHint)->io::Result<usize>{
        let Some(from)=self.0.get(offset as usize..) else{return Ok(0)};
        let n=from.len().min(buf.len());
        buf[..n].copy_from_slice(&from[..n]);
        Ok(n)
    }
}
