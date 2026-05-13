import os
from mutagen.id3 import ID3, TIT2, TPE1, TCON, TYER, ID3NoHeaderError

EMPTY_MP3_DATA = bytes.fromhex("FFFBE06400000000000000000000000000000000000000000000000000000000000000000000000000000000")

def create_mp3(filename, title, artist, genre, year):
    os.makedirs(os.path.dirname(filename), exist_ok=True)
    
    with open(filename, 'wb') as f:
        f.write(EMPTY_MP3_DATA)
        
    try:
        audio = ID3(filename)
    except ID3NoHeaderError:
        audio = ID3()
    
    if title:
        audio.add(TIT2(text=title))
    if artist:
        audio.add(TPE1(text=artist))
    if genre:
        audio.add(TCON(text=genre))
    if year:
        audio.add(TYER(text=str(year)))
        
    audio.save(filename)

target_dir = 'original_dir'

create_mp3(f'{target_dir}/GELIK.mp3', 'GELIK', 'MACAN', 'RAP', '2026')
create_mp3(f'{target_dir}/song2.mp3', 'Song Three', 'Artist A', 'Pop', '2010')
create_mp3(f'{target_dir}/song3.mp3', 'Song Two', 'Artist B', 'Pop', '2010')
create_mp3(f'{target_dir}/notags.mp3', None, None, None, None)

print(f"Test MP3s created successfully in '{target_dir}/'.")
