(function () {
    const Clutter = imports.gi.Clutter;
    let b = Clutter.get_default_backend();
    let out = ['get_default_seat=' + typeof b.get_default_seat];
    try { let seat = b.get_default_seat(); let vd = seat.create_virtual_device(Clutter.InputDeviceType.POINTER_DEVICE); out.push('virtual device ok: ' + !!vd + ' motion=' + typeof vd.notify_absolute_motion); } catch (e) { out.push('ERR ' + e); }
    return out.join(' | ');
})();
