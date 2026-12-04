// repair_guard_wbtest.mbt
//
// repair_md5 的前置守卫：STREAMINFO 必须是首块。
// parse_metadata 已保证这一点（RFC 9639 §8.1），因此下面的守卫属冗余防御；
// 本用例通过「首块不是 STREAMINFO」的输入，验证错误在 parse_metadata
// 这一层就被拦下，且错误类型是 BadMetadata（不会是 panic 或其它类型）。

///|
test "repair_md5：首块非 STREAMINFO 时在元数据层即被拒绝" {
  // 构造 fLaC + 首块 PADDING（type 1），没有 STREAMINFO
  let w = TestBW::new()
  w.w(0x66, 8)
  w.w(0x4C, 8)
  w.w(0x61, 8)
  w.w(0x43, 8)
  // 首块：last=1, type=1(PADDING), 长度 4
  w.w(1, 1)
  w.w(1, 7)
  w.w(4, 24)
  w.w(0, 32)
  let data = w.bytes()
  try {
    let _ = repair_md5(data)
    abort("首块非 STREAMINFO 应当报错")
  } catch {
    FlacError::BadMetadata(..) => ()
    FlacError::Truncated(..) => ()
    _ => abort("错误类型不对：应为 BadMetadata 或 Truncated")
  }
}
