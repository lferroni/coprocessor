function result = read_addr(addr, ram_name, COM_port)
  if (strcmp(ram_name, "BRAMA"))
    is_mem_b = uint8(0);
  elseif (strcmp(ram_name, "BRAMB"))
    is_mem_b = uint8(1);
  else
    error("Invalid RAM name.");
  end

  addr = uint16(addr);
  if addr > 1023
    error("Address out of range.");
  end

  byte1 = uint8(bitshift(bitand(addr, uint16(7)), 5));
  % 127 used as a bit mask to get the bits [6:0] of the adress
  addr_high = uint8(bitand(bitshift(addr, -3), uint16(127)));
  byte2 = bitor(bitshift(is_mem_b, 7), addr_high);

  write(COM_port, [byte1, byte2], "uint8");

  rx_bytes = read(COM_port, 2, "uint8");
  b0 = uint16(rx_bytes(1));
  b1 = uint16(bitand(rx_bytes(2), uint8(15)));
  result = bitor(bitshift(b1, 8), b0);
end