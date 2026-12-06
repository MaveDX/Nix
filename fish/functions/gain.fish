function gain --wraps='rsgain easy -S -m 4 /mnt/Media/music' --wraps='rsgain easy -S -m 4 /mnt/NVME/Music' --description 'alias gain=rsgain easy -S -m 4 /mnt/NVME/Music'
    rsgain easy -S -m 4 /mnt/NVME/Music $argv
end
