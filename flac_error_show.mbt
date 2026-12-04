// flac_error_show.mbt
//
// FlacError 的 Show 实现：供 CLI 与调用方直接打印/插值错误。
// 消息里保留结构化字段，便于日志检索与用户定位。

///|
pub impl Show for FlacError with fn to_string(self : FlacError) -> String {
  match self {
    Truncated(offset~, need~, actual~) =>
      "Truncated(offset=\{offset}, need=\{need}, actual=\{actual})"
    NotFlac => "NotFlac"
    BadMetadata(reason~) => "BadMetadata(\{reason})"
    BadFrameHeader(reason~) => "BadFrameHeader(\{reason})"
    BadCrc(kind~, expected~, actual~) =>
      "BadCrc(\{kind}: expected=\{expected}, actual=\{actual})"
    BadSubframe(reason~) => "BadSubframe(\{reason})"
    BadResidual(reason~) => "BadResidual(\{reason})"
    Md5Mismatch(expected~, actual~) =>
      "Md5Mismatch(expected=\{expected}, actual=\{actual})"
  }
}

///|
/// 新版工具链要求显式把 Show 的方法提升为普通方法，
/// 否则字符串插值无法直接使用该类型。
pub extend FlacError with Show::{to_string, output}
