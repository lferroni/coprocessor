% for coprocessor vector operations
function result = command2dev(cmd, arg2, arg3)

  if nargin == 2
    target_mem = [];
    port = arg2;
  elseif nargin == 3
    target_mem = arg2;
    port = arg3;
  end

  if (strcmp(cmd, 'sumVec'))
    raw_cmd = uint8(0x01);
  elseif (strcmp(cmd, 'avgVec'))
    raw_cmd = uint8(0x02);
  elseif (strcmp(cmd, 'manDist'))
    raw_cmd = uint8(0x03);
  elseif (strcmp(cmd, 'eucDist'))
    raw_cmd = uint8(0x07);
  elseif (strcmp(cmd, 'dotProd'))
    raw_cmd = uint8(0x08);
  elseif (strcmp(cmd, 'readVec'))
    if (strcmp(target_mem, "BRAMA"))
      raw_cmd = uint8(0x08);
    elseif (strcmp(target_mem, "BRAMB"))
      raw_cmd = uint8(0x09);
    else
      error('Invalid target memory');
    end
  else
    error('Invalid command');
  end

  fprintf('Sending command %d\n', raw_cmd);
  write(port, raw_cmd, "uint8");

  if (raw_cmd == uint8(0x03))
    rx_bytes = read(port, 4, "uint8");
    b0 = uint32(rx_bytes(1));
    b1 = uint32(bitand(rx_bytes(2), uint8(15)));
    b2 = uint32(rx_bytes(3));
    b3 = uint32(bitand(rx_bytes(4), uint8(15)));
    result = double(bitshift(bitor(bitshift(b3, 8), b2), 11) + bitor(bitshift(b1, 8), b0));
    return;
  end

  if (raw_cmd == uint8(0x08) || raw_cmd == uint8(0x07))
    rx_bytes = read(port, 4, "uint8");
    b0 = uint32(rx_bytes(1));
    b1 = uint32(rx_bytes(2));
    b2 = uint32(rx_bytes(3));
    b3 = uint32(bitand(rx_bytes(4), uint8(31)));
    result = double(bitor(bitor(b0, bitshift(b1, 8)), bitor(bitshift(b2, 16), bitshift(b3, 24))));
    return;
  end

  for i = 0:1024-1
    rx_bytes = read(port, 2, "uint8");
    b0 = uint16(rx_bytes(1));
    b1 = uint16(bitand(rx_bytes(2), uint8(15)));
    result(i+1) = double(bitor(bitshift(b1, 8), b0));
  end

  result = result(:);
  
end