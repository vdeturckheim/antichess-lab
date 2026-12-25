// Avoid repeated positional reads in high-volume Syzygy probes. Load only
// the small homogeneous tables that are touched, one copy per open file.
use shakmaty_syzygy::filesystem::{Filesystem, OsFilesystem, RandomAccessFile, ReadHint};
use std::{
    fs, io,
    path::{Path, PathBuf},
};
pub struct Cache;
struct Data(Vec<u8>);
impl Filesystem for Cache {
    fn read_dir(&self, path: &Path) -> io::Result<Vec<PathBuf>> {
        OsFilesystem::new().read_dir(path)
    }
    fn regular_file_size(&self, path: &Path) -> io::Result<u64> {
        OsFilesystem::new().regular_file_size(path)
    }
    fn open(&self, path: &Path) -> io::Result<Box<dyn RandomAccessFile>> {
        Ok(Box::new(Data(fs::read(path)?)))
    }
}
impl RandomAccessFile for Data {
    fn read_at(&self, buf: &mut [u8], offset: u64, _hint: ReadHint) -> io::Result<usize> {
        let start = usize::try_from(offset).unwrap_or(usize::MAX);
        let src = self.0.get(start..).unwrap_or_default();
        let n = buf.len().min(src.len());
        buf[..n].copy_from_slice(&src[..n]);
        Ok(n)
    }
}
