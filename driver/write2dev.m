function write2dev(file, ram_name, COM_port)
  fileID = fopen(file, 'r');

  if fileID == -1
    error('File cannot be opened.');
  end

  if (ram_name == "BRAMA")
    raw_cmd = uint8(0x01);
  elseif (ram_name == "BRAMB")
    raw_cmd = uint8(0x02);
  else
    fprintf('Invalid RAM name.');
    return;
  end
  
  write(COM_port, raw_cmd, "uint8");

  while ~feof(fileID)
    val = str2double(fgetl(fileID));
    val_11b = bitand(int32(val), 2047);
    % lower 8 bits
    byte_lsb = uint8(bitand(val_11b, 255));
    % mask 0111 for upper 3 bits
    byte_msb = uint8(bitand(bitshift(val_11b, -8), 7));
    write(COM_port, [byte_lsb, byte_msb], "uint8");
  end

  fclose(fileID);
end