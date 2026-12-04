// subframe_shift_wbtest.mbt
//
// RFC 9639 B.4：LPC 预测右移 MUST NOT 为负；合法范围 0..15（s(5) 的最高位
// 必须为 0）。负值（字段 16..31）属非法码流，必须报 BadSubframe。

///|
test "LPC 预测右移为负（-1/-16）：按 RFC B.4 拒绝" {
  for shift_field in [16, 31] {
    let w = TestBW::new()
    w.w(0, 1) // 无 wasted bits
    w.w(0b100000, 6) // LPC 阶 1
    w.w(0, 1) // wasted bits = 0
    w.w(100, 16) // warm-up
    w.w(3 - 1, 4) // 精度字段 2 → 精度 3
    w.w(shift_field, 5) // 负值字段（16..31）
    w.w(1, 3) // 系数 1
    try {
      let _ = tb_decode_subframe(w.bytes(), 4, 16)
      abort("负预测右移应当报 BadSubframe")
    } catch {
      FlacError::BadSubframe(..) => ()
      _ => abort("错误类型不对")
    }
  }
}

///|
test "LPC 预测右移 15（正边界）：可解码" {
  // shift=15，系数 2（精度 3），样本恒为 2：pred = (2*2)>>15 = 0，残差 2
  let w = TestBW::new()
  w.w(0, 1)
  w.w(0b100000, 6)
  w.w(0, 1)
  w.w(2, 16) // warm-up
  w.w(3 - 1, 4)
  w.w(15, 5) // shift 15
  w.w(2, 3) // 系数 2
  w.w(0, 2) // Rice
  w.w(0, 4) // partition order 0
  w.w(0, 4) // param 0
  for _ in 0..<3 {
    // 残差 2 → zigzag 4 → unary q=4（四个 0 + 1）
    w.w(0, 4)
    w.w(1, 1)
  }
  let xs = tb_decode_subframe(w.bytes(), 4, 16)
  @test.assert_eq(xs[0], 2L)
  for i in 0..<4 {
    @test.assert_eq(xs[i], 2L)
  }
}
