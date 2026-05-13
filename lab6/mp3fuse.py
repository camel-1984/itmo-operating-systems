import os
import sys
import stat
import errno
from fuse import FUSE, FuseOSError, Operations
from mutagen.id3 import ID3, ID3NoHeaderError

class MP3FUSE(Operations):
    def __init__(self, original_dir):
        self.original_dir = os.path.abspath(original_dir)
        self.files_map = {} 
        self.dir_tree = {
            'Artist': {},
            'Genre': {},
            'Year': {}
        }
        self._build_tree()

    def _build_tree(self):
        if not os.path.isdir(self.original_dir):
            print(f"Error: Directory {self.original_dir} not found.")
            return

        for filename in os.listdir(self.original_dir):
            if not filename.lower().endswith('.mp3'):
                continue

            filepath = os.path.join(self.original_dir, filename)
            
            artist = "Unknown Artist"
            genre = "Unknown Genre"
            year = "Unknown Year"

            try:
                tags = ID3(filepath)
                if 'TPE1' in tags: artist = str(tags['TPE1'])
                if 'TCON' in tags: genre = str(tags['TCON'])
                if 'TYER' in tags: 
                    year = str(tags['TYER'])
                elif 'TDRC' in tags:
                    year = str(tags['TDRC'])[:4]
            except ID3NoHeaderError:
                pass
            except Exception as e:
                print(f"Warning: Could not read tags from {filename}: {e}")

            self._add_to_tree('Artist', artist, filename, filepath)
            self._add_to_tree('Genre', genre, filename, filepath)
            self._add_to_tree('Year', year, filename, filepath)

    def _add_to_tree(self, category, tag_value, filename, original_filepath):
        safe_tag = str(tag_value).replace('/', '_').strip() or "Unknown"
        
        if safe_tag not in self.dir_tree[category]:
            self.dir_tree[category][safe_tag] = []
        
        if filename not in self.dir_tree[category][safe_tag]:
            self.dir_tree[category][safe_tag].append(filename)
         
        virtual_path = f"/{category}/{safe_tag}/{filename}"
        self.files_map[virtual_path] = original_filepath


    def getattr(self, path, fh=None):
        uid = os.getuid()
        gid = os.getgid()

        if path == '/':
            return dict(st_mode=(stat.S_IFDIR | 0o555), st_nlink=2, st_uid=uid, st_gid=gid)
            
        parts = path.lstrip('/').split('/')
        
        if len(parts) == 1 and parts[0] in self.dir_tree:
            return dict(st_mode=(stat.S_IFDIR | 0o555), st_nlink=2, st_uid=uid, st_gid=gid)
            
        if len(parts) == 2 and parts[0] in self.dir_tree and parts[1] in self.dir_tree[parts[0]]:
            return dict(st_mode=(stat.S_IFDIR | 0o555), st_nlink=2, st_uid=uid, st_gid=gid)
            
        if path in self.files_map:
            original_file = self.files_map[path]
            st = os.lstat(original_file)
            return dict(
                st_mode=(stat.S_IFREG | 0o444),
                st_nlink=1,
                st_size=st.st_size,
                st_ctime=st.st_ctime,
                st_mtime=st.st_mtime,
                st_atime=st.st_atime,
                st_uid=uid,
                st_gid=gid
            )

        raise FuseOSError(errno.ENOENT)

    def readdir(self, path, fh):
        dirents = ['.', '..']
        
        if path == '/':
            dirents.extend(self.dir_tree.keys())
        else:
            parts = path.lstrip('/').split('/')
            
            if len(parts) == 1 and parts[0] in self.dir_tree:
                dirents.extend(self.dir_tree[parts[0]].keys())
            
            elif len(parts) == 2 and parts[0] in self.dir_tree and parts[1] in self.dir_tree[parts[0]]:
                dirents.extend(self.dir_tree[parts[0]][parts[1]])
            else:
                raise FuseOSError(errno.ENOENT)
                
        return dirents

    def read(self, path, size, offset, fh):
        if path not in self.files_map:
            raise FuseOSError(errno.ENOENT)
            
        real_path = self.files_map[path]
        with open(real_path, 'rb') as f:
            f.seek(offset)
            return f.read(size)

    def write(self, path, data, offset, fh): raise FuseOSError(errno.EROFS)
    def mkdir(self, path, mode): raise FuseOSError(errno.EROFS)
    def rmdir(self, path): raise FuseOSError(errno.EROFS)
    def unlink(self, path): raise FuseOSError(errno.EROFS)
    def rename(self, old, new): raise FuseOSError(errno.EROFS)

if __name__ == '__main__':
    if len(sys.argv) != 3:
        print(f"Usage: {sys.argv[0]} <original_dir> <mount_point>")
        sys.exit(1)

    FUSE(MP3FUSE(sys.argv[1]), sys.argv[2], foreground=True, nothreads=True)
