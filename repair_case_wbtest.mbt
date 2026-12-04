// repair_case_wbtest.mbt
//
// repair_md5 的第二个真实场景：STREAMINFO MD5 全零（未设置）。
// libFLAC 对这类文件只给 WARNING 不校验，归档时无法判断音频是否损坏。
// repair_md5 应能补写正确 MD5，使其从此可校验。

///|
test "repair_md5：MD5 未设置（全零）时可补写，使其可校验" {
  let header = tb_flac_blocks(64, 44100, 1, 16, 64L, zeromd5(), [])
  let hdr = tb_frame_header(64, 44100, 0, 16, 0, 0, 9)
  let data = tb_flac(header, [tb_pack_frame(hdr, tb_sub_constant(7, 16))])
  // 全零 MD5：decode 不校验（不算错误）
  let f0 = decode(data)
  @test.assert_eq(f0.channels[0].length(), 64)
  let meta0 = parse_metadata(data)
  let mut all_zero = true
  for i in 0..<meta0.stream_info.md5.length() {
    if meta0.stream_info.md5.unsafe_get(i).to_int() != 0 {
      all_zero = false
    }
  }
  @test.assert_eq(all_zero, true)
  // 补写后：MD5 非零且可校验
  let fixed = repair_md5(data)
  let meta1 = parse_metadata(fixed)
  let mut still_zero = true
  for i in 0..<meta1.stream_info.md5.length() {
    if meta1.stream_info.md5.unsafe_get(i).to_int() != 0 {
      still_zero = false
    }
  }
  @test.assert_eq(still_zero, false)
  // 补写后 decode 通过校验，样本不变
  let f1 = decode(fixed)
  @test.assert_eq(f1.channels[0].length(), 64)
  @test.assert_eq(
    meta1.stream_info.md5.equal(compute_md5(meta1.stream_info, f1.channels)),
    true,
  )
}
