// cmd/main/main.mbt
//
// 命令行入口：读 .flac 文件 → 解码 → 输出 WAV；或 fix-md5 修复完整性记录。
//
// 退出码约定（脚本化调用依赖）：
//   0  成功
//   2  参数错误（缺参数、未知子命令）
//   3  解码/修复失败（输入非法、CRC 不符、MD5 不符、截断等）
//   4  文件 I/O 错误（读不到输入、写不了输出）

///|
/// 退出码：成功。
const EXIT_OK : Int32 = 0

///|
/// 退出码：参数错误。
const EXIT_USAGE : Int32 = 2

///|
/// 退出码：解码/修复失败。
const EXIT_INVALID_INPUT : Int32 = 3

///|
/// 退出码：文件 I/O 错误。
const EXIT_IO : Int32 = 4

///|
fn print_usage() -> Unit {
  println("用法:")
  println("  moon run cmd/main -- <input.flac> [output.wav]")
  println("  moon run cmd/main -- fix-md5 <input.flac> <output.flac>")
  println(
    "退出码: 0 成功 / 2 参数错误 / 3 解码或修复失败 / 4 文件 I/O 错误",
  )
}

///|
/// 解码 + 写 WAV；返回退出码。
fn decode_and_write(data : Bytes, output : String) -> Int32 {
  let file = @moonflac.decode(data) catch {
    e => {
      println("解码失败: \{e}")
      return EXIT_INVALID_INPUT
    }
  }
  let frames = if file.channels.length() > 0 {
    file.channels[0].length()
  } else {
    0
  }
  println(
    "采样率: \{file.info.sample_rate} Hz, 声道: \{file.info.channels}, 位深: \{file.info.bits_per_sample}, 样本: \{frames}",
  )
  let wav = @moonflac.wav_encode(
    file.channels,
    file.info.bits_per_sample,
    file.info.sample_rate,
  )
  @fs.write_bytes_to_file(output, wav) catch {
    @fs.IOError::IOError(msg) => {
      println("I/O 错误（写入）: \{msg}")
      return EXIT_IO
    }
  }
  println("已写入: \{output}")
  EXIT_OK
}

///|
/// 重算并写回 STREAMINFO MD5；返回退出码。
fn repair_and_write(data : Bytes, output : String) -> Int32 {
  let fixed = @moonflac.repair_md5(data) catch {
    e => {
      println("修复失败: \{e}")
      return EXIT_INVALID_INPUT
    }
  }
  @fs.write_bytes_to_file(output, fixed) catch {
    @fs.IOError::IOError(msg) => {
      println("I/O 错误（写入）: \{msg}")
      return EXIT_IO
    }
  }
  println("已修复 MD5 并写入: \{output}")
  EXIT_OK
}

///|
fn main {
  let args = @env.args()
  // 各后端 argv 形状不同：wasm-gc/native 是 [程序, 输入, 输出]，
  // js 是 [node, 脚本.js, 输入, 输出]——跳过程序路径后取参数。
  let mut base = 1
  if base < args.length() && args[base].has_suffix(".js") {
    base += 1
  }
  if base >= args.length() {
    print_usage()
    @env.exit(EXIT_USAGE)
    return
  }
  // 子命令 fix-md5：重写 STREAMINFO MD5，音频字节不变
  if args[base] == "fix-md5" {
    if base + 2 >= args.length() {
      print_usage()
      @env.exit(EXIT_USAGE)
      return
    }
    let input = args[base + 1]
    let output = args[base + 2]
    let data = @fs.read_file_to_bytes(input) catch {
      @fs.IOError::IOError(msg) => {
        println("I/O 错误（读取）: \{msg}")
        @env.exit(EXIT_IO)
        return
      }
    }
    let code = repair_and_write(data, output)
    @env.exit(code)
    return
  }
  // 未知子命令（以 - 开头视为选项，属于不支持）
  if args[base].has_prefix("-") {
    println("未知选项: \{args[base]}")
    print_usage()
    @env.exit(EXIT_USAGE)
    return
  }
  let input = args[base]
  let output = if base + 1 < args.length() {
    args[base + 1]
  } else {
    "\{input}.wav"
  }
  let data = @fs.read_file_to_bytes(input) catch {
    @fs.IOError::IOError(msg) => {
      println("I/O 错误（读取）: \{msg}")
      @env.exit(EXIT_IO)
      return
    }
  }
  let code = decode_and_write(data, output)
  @env.exit(code)
}
