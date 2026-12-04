// repair_wbtest.mbt
//
// repair_md5 判据：把 STREAMINFO 里错误的 MD5 重算并写回，使文件重新通过
// 完整性校验，且除那 16 字节外音频/元数据字节完全不变。

///|
test "repair_md5：错误 MD5 可被修复，音频字节不变" {
  // 64 样本常数流（值 7），STREAMINFO 写入全 0xAA 的错误 MD5
  let bad = tb_bytes([
    0xAA, 0xAA, 0xAA, 0xAA, 0xAA, 0xAA, 0xAA, 0xAA, 0xAA, 0xAA, 0xAA, 0xAA, 0xAA,
    0xAA, 0xAA, 0xAA,
  ])
  let header = tb_flac_blocks(64, 44100, 1, 16, 64L, bad, [])
  let hdr = tb_frame_header(64, 44100, 0, 16, 0, 0, 9)
  let data = tb_flac(header, [tb_pack_frame(hdr, tb_sub_constant(7, 16))])
  // 修复前：解码必须报 Md5Mismatch
  try {
    let _ = decode(data)
    abort("错误 MD5 应当报 Md5Mismatch")
  } catch {
    FlacError::Md5Mismatch(..) => ()
    _ => abort("错误类型不对")
  }
  let fixed = repair_md5(data)
  // 修复后：解码通过，样本数不变
  let f = decode(fixed)
  @test.assert_eq(f.channels[0].length(), 64)
  // 写回的 MD5 等于重算值
  let meta = parse_metadata(fixed)
  @test.assert_eq(
    meta.stream_info.md5.equal(compute_md5(meta.stream_info, f.channels)),
    true,
  )
  // 文件长度不变，且只有 STREAMINFO 的 MD5 16 字节（偏移 26..42）被改动
  @test.assert_eq(fixed.length(), data.length())
  for i in 0..<data.length() {
    if i < 26 || i >= 42 {
      @test.assert_eq(fixed.unsafe_get(i).to_int(), data.unsafe_get(i).to_int())
    }
  }
  // 幂等：再修一次结果相同
  let again = repair_md5(fixed)
  @test.assert_eq(again.equal(fixed), true)
}
