pub const ProgramInfo = struct {
    ProcessName: []const u8,
};

pub const ProgramInfoError = error{
    NotFound,
};

pub const PortInfo = struct {
    LocalAddress: []const u8,
    LocalPort: u16,
    OwningProcess: u16,
};

pub const CheckPortError = error{
    NotFound,
};

pub const KillProgramError = error{
    NotFound,
};
