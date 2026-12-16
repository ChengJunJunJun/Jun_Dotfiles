cd "$HOME/.claude/skills" || exit 1
a=(synced/*(N/)); msg=''
if (( $#a != 1 )); then msg='同步账户目录缺失或不唯一，未改动链接。'; else
 for s in docx pptx xlsx pdf skill-creator deep-research; do
  p=$a[1]/$s
  if [[ ! -f $p/SKILL.md || ( -e $s && ! -L $s ) ]]; then msg+="请检查 $s；"
  elif [[ ! $s -ef $p ]]; then
   if [[ -L $s && $(readlink $s) != synced/*/$s ]]; then msg+="保留自定义链接 $s；"
   elif ln -sfn "$p" "$s"; then msg+="已修复 $s；"; else msg+="修复失败 $s；"; fi
  fi
 done
fi
if [[ -n $msg ]]; then printf '{"systemMessage":"%s"}\n' "$msg"; fi
