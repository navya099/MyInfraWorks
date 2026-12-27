extends "res://scripts/dxf_window.gd"
const CrossDxf=preload("res://scripts/section_dxf_geometry.gd")
var search_input: LineEdit
var review_range={}
var review_begin: LineEdit
var review_end: LineEdit
var navigation_buttons=[]
var row_stations={}
const COLLECTION_HISTORY_LIMIT=20
var collection_redo_history: Array[Array]=[]
var redo_collection_button: Button
var collection_undo_history: Array[Array]=[]
var undo_collection_button: Button
var collection_revision=-1
var collected_stations: Array[float]=[]
var collection_jump_button: Button
const STATION_LIST_MAX_BYTES=64*1024
var station_import_duplicates_row: HBoxContainer
var station_import_duplicates_title: Label
var station_import_copy_duplicates_button: Button
var station_import_duplicates_list: TextEdit
var station_import_removed_title: Label
var station_import_removed_list: TextEdit
var station_import_new_only: CheckBox
var station_import_list_title: Label
var station_import_list: TextEdit
var station_import_dialog: ConfirmationDialog
var station_import_reload_button: Button
var station_import_switch_mode_button: Button
var station_import_order_button: Button
var station_import_order_dialog: AcceptDialog
var station_import_order_table: Tree
var station_import_order_changed_only: CheckBox
var station_import_order_search: LineEdit
var station_import_order_search_result: Label
var order_jump_current: Button
var order_previous_change: Button
var order_next_change: Button
var order_jump_replacement: Button
var station_import_copy_order_button: Button
var station_import_preview_select_file_button: Button
var station_import_error_dialog: AcceptDialog
var station_import_error_list: TextEdit
var station_import_copy_errors_button: Button
var station_import_retry_button: Button
var station_import_capacity_replace_button: Button
var station_import_select_file_button: Button
var station_import_file_dialogs: Dictionary[bool,FileDialog]={}
var station_import_previous_dialog: Window
var station_import_retry_path: String
var station_import_retry_replace: bool
var station_import_preview: Dictionary={}
var save_collection_button: Button
var copy_collection_column_button: Button
var copy_collection_button: Button
var collection_previous: Button
var collection_jump_first: Button
var collection_number_range: Label
var collection_search: LineEdit
var collection_current_button: Button
var collection_search_button: Button
var collection_number: LineEdit
var collection_jump_number: Button
var collection_jump_last: Button
var collection_next: Button
var collection_position: Label
var collection_last: Button
var collection_first: Button
var collection_up: Button
var collection_down: Button
var sort_collection_button: Button
var collection_picker: OptionButton
var remove_collection_button: Button
var remove_displayed_button: Button
var uncollected_only: CheckBox
var collected_only: CheckBox
var collect_displayed_button: Button
var collection_button: Button
var apply_collection_button: Button
var recalculate_selected_button: Button
var recalculate_review_button: Button
var full_report_text=""
var report_include_summary: CheckBox
var details_only: CheckBox
var result_sort: OptionButton
var wrap_results: CheckBox
var default_result_font=14
var settings_rows=[]
var collapse_button: Button
var preset_export_dialog: FileDialog
var preset_import_dialog: FileDialog
var selected_summary: Label
var missing_type: OptionButton
var missing_only: CheckBox
var result_csv_button: Button
var result_csv_dialog: FileDialog
var report_button: Button
var report_dialog: FileDialog
var copy_button: Button
var reach: SpinBox
var lateral_step: SpinBox
var columns: SpinBox
var begin_input: LineEdit
var end_input: LineEdit
var range_length=-1.0
var requested_inputs=PackedStringArray()
var extra_input: LineEdit
var include_boundaries: CheckBox
var grid_enabled: CheckBox
var grid_interval: SpinBox
var export_ground: CheckBox
var export_axes: CheckBox
var export_design: CheckBox
var common_datum_enabled: CheckBox
var common_datum_input: SpinBox
var number_sections: CheckBox
var text_height_input: SpinBox
var label_decimals: SpinBox
var chainage_labels: CheckBox
var extras_only: CheckBox

func _ready():
 super._ready()
 table.gui_input.connect(func(event):
  if handle_result_input(event):table.accept_event())
 table.tooltip_text="Ctrl+휠: 글자 크기 · Ctrl+0: 기본 크기 · Alt+←/→: 이전/다음 횡단"
 title="횡단 DXF 일괄 내보내기"
 copy_button=Button.new()
 copy_button.text="산출 결과 복사"
 copy_button.disabled=true
 copy_button.pressed.connect(copy_result)
 settings.add_child(copy_button)
 report_button=Button.new()
 report_button.text="결과 TXT 저장"
 report_button.disabled=true
 settings.add_child(report_button)
 result_csv_button=Button.new()
 result_csv_button.text="결과 CSV 저장"
 result_csv_button.disabled=true
 settings.add_child(result_csv_button)
 result_csv_dialog=FileDialog.new()
 result_csv_dialog.access=FileDialog.ACCESS_FILESYSTEM
 result_csv_dialog.file_mode=FileDialog.FILE_MODE_SAVE_FILE
 result_csv_dialog.filters=PackedStringArray(["*.csv ; Cross-section result table"])
 add_child(result_csv_dialog)
 result_csv_button.pressed.connect(func():result_csv_dialog.popup_centered_ratio(0.7))
 result_csv_dialog.file_selected.connect(save_result_csv)
 missing_only=CheckBox.new()
 missing_only.text="결측 횡단만 표시"
 missing_only.toggled.connect(func(_enabled):render_result())
 settings.add_child(missing_only)
 missing_type=OptionButton.new()
 for label in ["모든 결측","원지반 결측","설계 결측","전체 표본 결측","유효 50% 미만","유효 75% 미만","유효 90% 미만","유효 100% 미만"]:missing_type.add_item(label)
 missing_type.disabled=true
 missing_type.item_selected.connect(func(_index):render_result())
 missing_only.toggled.connect(func(enabled):missing_type.disabled=not enabled)
 settings.add_child(missing_type)
 report_dialog=FileDialog.new()
 report_dialog.access=FileDialog.ACCESS_FILESYSTEM
 report_dialog.file_mode=FileDialog.FILE_MODE_SAVE_FILE
 report_dialog.filters=PackedStringArray(["*.txt ; Cross-section result report"])
 add_child(report_dialog)
 report_button.pressed.connect(func():report_dialog.popup_centered_ratio(0.7))
 report_dialog.file_selected.connect(save_report)
 coordinate_mode.hide()
 interval.min_value=1
 interval.max_value=10000
 interval.value=1000
 settings.get_child(0).text="횡단 측점 간격(m)"
 var extra=HBoxContainer.new()
 var root=table.get_parent()
 root.add_child(extra)
 root.move_child(extra,1)
 reach=number(extra,"조사 반폭(m)",100,5,10000,1)
 lateral_step=number(extra,"횡단 간격(m)",2,0.1,50,0.1)
 columns=number(extra,"배치 열 수",3,1,8,1)
 grid_enabled=CheckBox.new()
 grid_enabled.text="격자·표고 눈금"
 extra.add_child(grid_enabled)
 grid_interval=number(extra,"격자(m)",10,0.5,1000,0.5)
 grid_interval.editable=false
 grid_enabled.toggled.connect(func(enabled):grid_interval.editable=enabled;invalidate())
 var range_row=HBoxContainer.new()
 root.add_child(range_row)
 root.move_child(range_row,2)
 for title_text in ["시작 STA(m)","끝 STA(m)"]:
  var label=Label.new()
  label.text=title_text
  range_row.add_child(label)
  var input=LineEdit.new()
  input.custom_minimum_size.x=150
  input.max_length=32
  input.text_changed.connect(func(_text):invalidate())
  range_row.add_child(input)
  if begin_input==null:begin_input=input
  else:end_input=input
 var full_button=Button.new()
 full_button.text="전체 범위"
 full_button.pressed.connect(full_range)
 range_row.add_child(full_button)
 include_boundaries=CheckBox.new()
 include_boundaries.text="주요 선형 경계 포함"
 include_boundaries.toggled.connect(func(_enabled):invalidate())
 range_row.add_child(include_boundaries)
 var style_row=HBoxContainer.new()
 root.add_child(style_row)
 chainage_labels=CheckBox.new()
 chainage_labels.text="STA km+m 표기"
 chainage_labels.toggled.connect(func(_enabled):invalidate())
 style_row.add_child(chainage_labels)
 label_decimals=number(style_row,"STA 소수",3,0,3,1)
 var extra_row=HBoxContainer.new()
 root.add_child(extra_row)
 root.move_child(extra_row,3)
 var extra_label=Label.new()
 extra_label.text="추가 STA(m)"
 extras_only=CheckBox.new()
 extras_only.text="추가 STA만 출력"
 extras_only.toggled.connect(func(enabled):
  interval.editable=not enabled
  include_boundaries.disabled=enabled
  invalidate())
 extra_row.add_child(extras_only)
 extra_row.add_child(extra_label)
 extra_input=LineEdit.new()
 extra_input.placeholder_text="예: 0+123.45, 567.89 · 쉼표 구분 · 최대 100개"
 extra_input.max_length=3000
 extra_input.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 extra_input.text_changed.connect(func(_text):invalidate())
 extra_row.add_child(extra_input)
 var current_button=Button.new()
 current_button.text="현재 STA 추가"
 current_button.pressed.connect(add_current_station)
 extra_row.add_child(current_button)
 var clear_button=Button.new()
 clear_button.text="비우기"
 clear_button.pressed.connect(func():extra_input.text="";invalidate())
 extra_row.add_child(clear_button)
 text_height_input=number(style_row,"글자(m, 0=자동)",0,0,5,0.1)
 number_sections=CheckBox.new()
 number_sections.text="횡단 번호"
 number_sections.toggled.connect(func(_enabled):invalidate())
 style_row.add_child(number_sections)
 var datum_row=HBoxContainer.new()
 root.add_child(datum_row)
 root.move_child(style_row,4)
 root.move_child(datum_row,5)
 common_datum_enabled=CheckBox.new()
 common_datum_enabled.text="공통 DATUM 사용"
 datum_row.add_child(common_datum_enabled)
 common_datum_input=number(datum_row,"기준표고(m)",0,-100000,100000,0.1)
 common_datum_input.editable=false
 for title_text in ["원지반 출력","설계선 출력"]:
  var toggle=CheckBox.new()
  toggle.text=title_text
  toggle.button_pressed=true
  toggle.toggled.connect(func(_enabled):invalidate())
  datum_row.add_child(toggle)
  if export_ground==null:export_ground=toggle
  else:export_design=toggle
 export_axes=CheckBox.new()
 export_axes.text="축선 출력"
 export_axes.button_pressed=true
 export_axes.toggled.connect(func(_enabled):invalidate())
 datum_row.add_child(export_axes)
 common_datum_enabled.toggled.connect(func(enabled):common_datum_input.editable=enabled;invalidate())
 var reset_button=Button.new()
 reset_button.text="출력 설정 초기화"
 reset_button.pressed.connect(reset_settings)
 style_row.add_child(reset_button)
 var navigation_row=HBoxContainer.new()
 root.add_child(navigation_row)
 root.move_child(navigation_row,6)
 for direction in [-1,1]:
  var button=Button.new()
  button.text="이전 횡단" if direction<0 else "다음 횡단"
  button.disabled=true
  button.pressed.connect(move_result.bind(direction))
  navigation_row.add_child(button)
  navigation_buttons.append(button)
 search_input=LineEdit.new()
 search_input.placeholder_text="검색 STA (m 또는 km+m)"
 search_input.custom_minimum_size.x=180
 search_input.max_length=32
 navigation_row.add_child(search_input)
 var find_button=Button.new()
 find_button.text="가까운 횡단 찾기"
 find_button.disabled=true
 find_button.pressed.connect(find_result)
 search_input.text_submitted.connect(func(_text):find_result())
 navigation_row.add_child(find_button)
 navigation_buttons.append(find_button)
 var current_result=Button.new()
 current_result.text="현재 STA 결과 찾기"
 current_result.disabled=true
 current_result.pressed.connect(find_current_result)
 navigation_row.add_child(current_result)
 navigation_buttons.append(current_result)
 var worst_row=HBoxContainer.new()
 root.add_child(worst_row)
 for ground in [true,false]:
  var button=Button.new()
  button.text="원지반 유효 최저로 이동" if ground else "설계 유효 최저로 이동"
  button.disabled=true
  button.pressed.connect(find_worst_result.bind(ground))
  worst_row.add_child(button)
  navigation_buttons.append(button)
 var preset_row=HBoxContainer.new()
 root.add_child(preset_row)
 root.move_child(preset_row,7)
 for action in ["설정 저장","설정 불러오기"]:
  var button=Button.new()
  button.text=action
  if action=="설정 저장":button.pressed.connect(func():save_preset())
  else:button.pressed.connect(func():load_preset())
  preset_row.add_child(button)
 for exporting in [true,false]:
  var dialog=FileDialog.new()
  dialog.access=FileDialog.ACCESS_FILESYSTEM
  dialog.file_mode=FileDialog.FILE_MODE_SAVE_FILE if exporting else FileDialog.FILE_MODE_OPEN_FILE
  dialog.filters=PackedStringArray(["*.cfg ; Cross-section export settings"])
  dialog.title="출력 설정 파일 내보내기" if exporting else "출력 설정 파일 가져오기"
  add_child(dialog)
  if exporting:
   preset_export_dialog=dialog
   dialog.file_selected.connect(save_preset)
  else:
   preset_import_dialog=dialog
   dialog.file_selected.connect(load_preset)
  var button=Button.new()
  button.text="설정 파일 내보내기" if exporting else "설정 파일 가져오기"
  button.pressed.connect(dialog.popup_centered_ratio.bind(0.7))
  preset_row.add_child(button)
 selected_summary=Label.new()
 selected_summary.text="선택 횡단: 없음"
 selected_summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 root.add_child(selected_summary)
 root.move_child(selected_summary,8)
 settings_rows=[extra,range_row,extra_row,style_row,datum_row,preset_row]
 collapse_button=Button.new()
 collapse_button.text="설정 접기"
 collapse_button.toggle_mode=true
 collapse_button.toggled.connect(set_settings_collapsed)
 var view_row=HBoxContainer.new()
 root.add_child(view_row)
 root.move_child(view_row,9)
 view_row.add_child(collapse_button)
 default_result_font=table.get_theme_font_size("font_size")
 for action in ["결과 글자 −","결과 글자 +","글자 기본값"]:
  var button=Button.new()
  button.text=action
  if action=="글자 기본값":button.pressed.connect(func():set_result_font(default_result_font))
  elif action=="결과 글자 +":button.pressed.connect(func():set_result_font(table.get_theme_font_size("font_size")+2))
  else:button.pressed.connect(func():set_result_font(table.get_theme_font_size("font_size")-2))
  view_row.add_child(button)
 wrap_results=CheckBox.new()
 wrap_results.text="결과 자동 줄바꿈"
 wrap_results.toggled.connect(func(enabled):
  table.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY if enabled else TextEdit.LINE_WRAPPING_NONE)
 view_row.add_child(wrap_results)
 details_only=CheckBox.new()
 details_only.text="상세 목록만 표시"
 details_only.toggled.connect(func(_enabled):render_result())
 view_row.add_child(details_only)
 result_sort=OptionButton.new()
 for label in ["STA 순","원지반 유효 낮은 순","설계 유효 낮은 순"]:result_sort.add_item(label)
 result_sort.item_selected.connect(func(_index):render_result())
 view_row.add_child(result_sort)
 root.move_child(worst_row,table.get_index())
 var export_row=HBoxContainer.new()
 root.add_child(export_row)
 root.move_child(export_row,1)
 for control in [csv_button,copy_button,report_button,result_csv_button]:control.reparent(export_row)
 report_include_summary=CheckBox.new()
 report_include_summary.text="TXT 전체 요약 포함"
 report_include_summary.button_pressed=true
 export_row.add_child(report_include_summary)
 recalculate_review_button=Button.new()
 recalculate_review_button.text="표시 STA로 재산출"
 recalculate_review_button.disabled=true
 recalculate_review_button.pressed.connect(recalculate_review)
 export_row.add_child(recalculate_review_button)
 recalculate_selected_button=Button.new()
 recalculate_selected_button.text="선택 횡단 재산출"
 recalculate_selected_button.disabled=true
 recalculate_selected_button.pressed.connect(recalculate_selected)
 export_row.add_child(recalculate_selected_button)
 collection_button=Button.new()
 collection_button.text="선택 STA 담기"
 collection_button.disabled=true
 collection_button.pressed.connect(collect_selected_station)
 worst_row.add_child(collection_button)
 collect_displayed_button=Button.new()
 collect_displayed_button.text="표시 STA 모두 담기"
 collect_displayed_button.disabled=true
 collect_displayed_button.pressed.connect(collect_displayed_stations)
 worst_row.add_child(collect_displayed_button)
 remove_displayed_button=Button.new()
 remove_displayed_button.text="표시 STA 모두 빼기"
 remove_displayed_button.disabled=true
 remove_displayed_button.pressed.connect(remove_displayed_stations)
 worst_row.add_child(remove_displayed_button)
 apply_collection_button=Button.new()
 apply_collection_button.disabled=true
 apply_collection_button.pressed.connect(calculate_collection)
 worst_row.add_child(apply_collection_button)
 var clear_collection=Button.new()
 clear_collection.text="담은 STA 비우기"
 clear_collection.pressed.connect(func():
  if collected_stations.is_empty():return
  remember_collection()
  collected_stations.clear()
  refresh_collection_view())
 worst_row.add_child(clear_collection)
 collection_picker=OptionButton.new()
 collection_picker.tooltip_text="담은 STA 목록 (m)"
 worst_row.add_child(collection_picker)
 collection_jump_button=Button.new()
 collection_jump_button.text="담은 STA로 이동"
 collection_jump_button.pressed.connect(jump_to_collected_station)
 worst_row.add_child(collection_jump_button)
 remove_collection_button=Button.new()
 remove_collection_button.text="담은 STA 제거"
 remove_collection_button.pressed.connect(remove_collected_station)
 worst_row.add_child(remove_collection_button)
 copy_collection_button=Button.new()
 copy_collection_button.text="담은 STA 복사"
 copy_collection_button.pressed.connect(copy_collected_stations)
 worst_row.add_child(copy_collection_button)
 copy_collection_column_button=Button.new()
 copy_collection_column_button.text="담은 STA 한 열로 복사"
 copy_collection_column_button.pressed.connect(copy_collected_stations.bind("\n"))
 worst_row.add_child(copy_collection_column_button)
 var paste_button=Button.new()
 paste_button.text="STA 붙여넣기"
 paste_button.pressed.connect(func():paste_collected_stations(DisplayServer.clipboard_get()))
 worst_row.add_child(paste_button)
 undo_collection_button=Button.new()
 undo_collection_button.text="STA 편집 되돌리기"
 undo_collection_button.pressed.connect(undo_collection_edit)
 worst_row.add_child(undo_collection_button)
 redo_collection_button=Button.new()
 redo_collection_button.text="STA 편집 다시 실행"
 redo_collection_button.pressed.connect(redo_collection_edit)
 worst_row.add_child(redo_collection_button)
 sort_collection_button=Button.new()
 sort_collection_button.text="담은 STA 정렬"
 sort_collection_button.pressed.connect(sort_collected_stations)
 worst_row.add_child(sort_collection_button)
 collection_up=Button.new()
 collection_up.text="STA 위로"
 collection_up.pressed.connect(move_collected_station.bind(-1))
 worst_row.add_child(collection_up)
 collection_first=Button.new()
 collection_first.text="STA 맨 앞으로"
 collection_first.pressed.connect(move_collected_station_to.bind(0))
 worst_row.add_child(collection_first)
 collection_last=Button.new()
 collection_last.text="STA 맨 뒤로"
 collection_last.pressed.connect(func():move_collected_station_to(collected_stations.size()-1))
 worst_row.add_child(collection_last)
 collection_position=Label.new()
 worst_row.add_child(collection_position)
 collection_previous=Button.new()
 collection_previous.text="이전 담은 STA"
 collection_previous.pressed.connect(step_collected_station.bind(-1))
 worst_row.add_child(collection_previous)
 collection_next=Button.new()
 collection_next.text="다음 담은 STA"
 collection_next.pressed.connect(step_collected_station.bind(1))
 worst_row.add_child(collection_next)
 collection_jump_first=Button.new()
 collection_jump_first.text="첫 담은 STA"
 collection_jump_first.pressed.connect(navigate_collected_station.bind(0))
 worst_row.add_child(collection_jump_first)
 collection_jump_last=Button.new()
 collection_jump_last.text="마지막 담은 STA"
 collection_jump_last.pressed.connect(func():navigate_collected_station(collected_stations.size()-1))
 worst_row.add_child(collection_jump_last)
 var number_row=HBoxContainer.new()
 root.add_child(number_row)
 root.move_child(number_row,worst_row.get_index()+1)
 collection_number=LineEdit.new()
 collection_number.custom_minimum_size.x=80
 collection_number.placeholder_text="목록 번호"
 collection_number.tooltip_text="담은 STA 목록 번호"
 number_row.add_child(collection_number)
 collection_number.text_submitted.connect(submit_collection_number)
 collection_number.gui_input.connect(handle_collection_number_input)
 collection_jump_number=Button.new()
 collection_jump_number.text="목록 번호로 이동"
 collection_jump_number.pressed.connect(func():submit_collection_number(collection_number.text))
 number_row.add_child(collection_jump_number)
 collection_number_range=Label.new()
 number_row.add_child(collection_number_range)
 collection_search=LineEdit.new()
 collection_search.placeholder_text="담은 STA 검색 (m 또는 km+m)"
 collection_search.custom_minimum_size.x=180
 collection_search.max_length=32
 collection_search.text_submitted.connect(find_collected_station)
 number_row.add_child(collection_search)
 collection_search_button=Button.new()
 collection_search_button.text="가까운 담은 STA"
 collection_search_button.pressed.connect(func():find_collected_station(collection_search.text))
 number_row.add_child(collection_search_button)
 collection_current_button=Button.new()
 collection_current_button.text="현재 위치에서 가까운 담은 STA"
 collection_current_button.pressed.connect(find_collected_from_current)
 number_row.add_child(collection_current_button)
 save_collection_button=Button.new()
 save_collection_button.text="담은 STA 저장"
 number_row.add_child(save_collection_button)
 var load_collection_button=Button.new()
 load_collection_button.text="STA 파일 불러오기"
 load_collection_button.tooltip_text="산출 후 TXT 파일의 STA를 담은 목록에 추가합니다."
 number_row.add_child(load_collection_button)
 var replace_collection_button=Button.new()
 replace_collection_button.text="STA 파일로 교체"
 replace_collection_button.tooltip_text="파일 검증 후 담은 목록 전체를 교체합니다. STA 편집 되돌리기를 사용할 수 있습니다."
 number_row.add_child(replace_collection_button)
 station_import_dialog=ConfirmationDialog.new()
 station_import_dialog.title="STA 파일 가져오기 미리보기"
 station_import_dialog.dialog_autowrap=true
 station_import_dialog.ok_button_text="적용"
 station_import_dialog.cancel_button_text="취소"
 station_import_dialog.dialog_hide_on_ok=false
 station_import_dialog.confirmed.connect(func():
  station_import_dialog.hide()
  apply_station_import_preview()
 )
 station_import_dialog.canceled.connect(func():station_import_preview.clear())
 add_child(station_import_dialog)
 station_import_reload_button=station_import_dialog.add_button("같은 파일 다시 읽기")
 station_import_reload_button.pressed.connect(reload_station_import_preview)
 station_import_preview_select_file_button=station_import_dialog.add_button("다른 파일 선택")
 station_import_preview_select_file_button.pressed.connect(func():
  if not station_import_preview.is_empty():
   select_another_station_file(station_import_preview.path,station_import_preview.prepared.replace_list,station_import_dialog)
 )
 station_import_error_dialog=AcceptDialog.new()
 station_import_error_dialog.title="STA 파일 검증 오류"
 station_import_error_dialog.dialog_autowrap=true
 station_import_error_dialog.ok_button_text="닫기"
 add_child(station_import_error_dialog)
 station_import_error_list=TextEdit.new()
 station_import_error_list.editable=false
 station_import_error_list.custom_minimum_size=Vector2(420,180)
 station_import_error_dialog.add_child(station_import_error_list)
 station_import_copy_errors_button=station_import_error_dialog.add_button("오류 내역 복사")
 station_import_copy_errors_button.pressed.connect(copy_station_import_errors)
 station_import_retry_button=station_import_error_dialog.add_button("같은 파일 다시 읽기")
 station_import_retry_button.pressed.connect(retry_station_import)
 station_import_capacity_replace_button=station_import_error_dialog.add_button("교체 미리보기",true)
 station_import_capacity_replace_button.hide()
 station_import_capacity_replace_button.pressed.connect(retry_station_import.bind(true))
 station_import_select_file_button=station_import_error_dialog.add_button("다른 파일 선택")
 station_import_select_file_button.pressed.connect(func():
  select_another_station_file(station_import_retry_path,station_import_retry_replace,station_import_error_dialog)
 )
 var preview_lists=VBoxContainer.new()
 station_import_dialog.add_child(preview_lists)
 var preview_options=HBoxContainer.new()
 preview_lists.add_child(preview_options)
 station_import_new_only=CheckBox.new()
 station_import_new_only.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 station_import_new_only.toggled.connect(update_station_import_list)
 preview_options.add_child(station_import_new_only)
 station_import_switch_mode_button=Button.new()
 station_import_switch_mode_button.pressed.connect(reload_station_import_preview.bind(true))
 preview_options.add_child(station_import_switch_mode_button)
 station_import_order_dialog=AcceptDialog.new()
 station_import_order_dialog.title="유지 STA 순서 비교"
 station_import_order_dialog.ok_button_text="닫기"
 station_import_order_dialog.transient=true
 station_import_order_dialog.exclusive=true
 station_import_dialog.add_child(station_import_order_dialog)
 var order_content=VBoxContainer.new()
 station_import_order_dialog.add_child(order_content)
 var order_search_row=HBoxContainer.new()
 order_content.add_child(order_search_row)
 station_import_order_search=LineEdit.new()
 station_import_order_search.placeholder_text="유지 STA 검색 (m 또는 km+m)"
 station_import_order_search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 station_import_order_search.text_submitted.connect(find_station_import_order)
 order_search_row.add_child(station_import_order_search)
 var order_search_button=Button.new()
 order_search_button.text="순번 찾기"
 order_search_button.pressed.connect(func():find_station_import_order(station_import_order_search.text))
 order_search_row.add_child(order_search_button)
 var order_result_row=HBoxContainer.new()
 order_content.add_child(order_result_row)
 station_import_order_search_result=Label.new()
 station_import_order_search_result.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 order_result_row.add_child(station_import_order_search_result)
 order_jump_current=Button.new()
 order_jump_current.text="현재로 이동"
 order_jump_current.pressed.connect(jump_to_order_match.bind(order_jump_current,1))
 order_result_row.add_child(order_jump_current)
 order_jump_replacement=Button.new()
 order_jump_replacement.text="교체 후로 이동"
 order_jump_replacement.pressed.connect(jump_to_order_match.bind(order_jump_replacement,2))
 order_result_row.add_child(order_jump_replacement)
 station_import_order_search.text_changed.connect(func(_value):clear_station_order_search())
 station_import_order_changed_only=CheckBox.new()
 station_import_order_changed_only.text="변경된 순번만 보기"
 station_import_order_changed_only.toggled.connect(update_station_import_order_filter)
 var order_navigation=HBoxContainer.new()
 order_content.add_child(order_navigation)
 station_import_order_changed_only.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 order_navigation.add_child(station_import_order_changed_only)
 order_previous_change=Button.new()
 order_previous_change.text="이전 변경"
 order_previous_change.pressed.connect(step_order_change.bind(-1))
 order_navigation.add_child(order_previous_change)
 order_next_change=Button.new()
 order_next_change.text="다음 변경"
 order_next_change.pressed.connect(step_order_change.bind(1))
 order_navigation.add_child(order_next_change)
 station_import_order_table=Tree.new()
 station_import_order_table.custom_minimum_size=Vector2(390,190)
 station_import_order_table.size_flags_vertical=Control.SIZE_EXPAND_FILL
 station_import_order_table.columns=3
 station_import_order_table.select_mode=Tree.SELECT_SINGLE
 station_import_order_table.tooltip_text="현재 또는 교체 후 STA를 더블클릭하거나 선택 후 Enter를 눌러 순번을 찾습니다."
 station_import_order_table.item_activated.connect(lookup_order_cell)
 station_import_order_table.hide_root=true
 station_import_order_table.column_titles_visible=true
 station_import_order_table.set_column_title(0,"순번")
 station_import_order_table.set_column_expand(0,false)
 station_import_order_table.set_column_title(1,"현재 (m)")
 station_import_order_table.set_column_title(2,"교체 후 (m)")
 order_content.add_child(station_import_order_table)
 station_import_copy_order_button=station_import_order_dialog.add_button("비교표 복사")
 station_import_copy_order_button.pressed.connect(copy_station_import_order)
 station_import_order_button=Button.new()
 station_import_order_button.text="순서 비교"
 station_import_order_button.hide()
 station_import_order_button.pressed.connect(func():
  station_import_order_search.clear()
  clear_station_order_search()
  update_station_import_order_filter(station_import_order_changed_only.button_pressed)
  station_import_order_dialog.popup_centered(Vector2i(460,370))
  station_import_order_search.grab_focus()
 )
 preview_options.add_child(station_import_order_button)
 station_import_list_title=Label.new()
 preview_lists.add_child(station_import_list_title)
 station_import_list=TextEdit.new()
 station_import_list.editable=false
 station_import_list.custom_minimum_size=Vector2(420,200)
 station_import_list.size_flags_vertical=Control.SIZE_EXPAND_FILL
 preview_lists.add_child(station_import_list)
 station_import_removed_title=Label.new()
 preview_lists.add_child(station_import_removed_title)
 station_import_removed_list=TextEdit.new()
 station_import_removed_list.editable=false
 station_import_removed_list.custom_minimum_size.y=90
 preview_lists.add_child(station_import_removed_list)
 station_import_duplicates_row=HBoxContainer.new()
 preview_lists.add_child(station_import_duplicates_row)
 station_import_duplicates_title=Label.new()
 station_import_duplicates_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 station_import_duplicates_row.add_child(station_import_duplicates_title)
 station_import_copy_duplicates_button=Button.new()
 station_import_copy_duplicates_button.text="중복 내역 복사"
 station_import_copy_duplicates_button.pressed.connect(copy_station_import_duplicates)
 station_import_duplicates_row.add_child(station_import_copy_duplicates_button)
 station_import_duplicates_list=TextEdit.new()
 station_import_duplicates_list.editable=false
 station_import_duplicates_list.custom_minimum_size.y=90
 preview_lists.add_child(station_import_duplicates_list)
 for action in [save_collection_button,load_collection_button,replace_collection_button]:
  var dialog=FileDialog.new()
  dialog.title=action.text
  dialog.access=FileDialog.ACCESS_FILESYSTEM
  dialog.file_mode=FileDialog.FILE_MODE_SAVE_FILE if action==save_collection_button else FileDialog.FILE_MODE_OPEN_FILE
  dialog.filters=PackedStringArray(["*.txt ; STA 목록"])
  add_child(dialog)
  if action==save_collection_button:
   dialog.current_file="stations.txt"
   dialog.file_selected.connect(save_collected_stations)
  else:
   var replace_list=action==replace_collection_button
   station_import_file_dialogs[replace_list]=dialog
   dialog.file_selected.connect(preview_station_import.bind(replace_list))
   dialog.canceled.connect(restore_station_import_dialog)
  action.pressed.connect(dialog.popup_centered_ratio.bind(0.7))
 collection_down=Button.new()
 collection_down.text="STA 아래로"
 collection_down.pressed.connect(move_collected_station.bind(1))
 worst_row.add_child(collection_down)
 collection_picker.item_selected.connect(func(_index):update_collection_move_buttons())
 update_collection_button()
 var filter_row=HBoxContainer.new()
 root.add_child(filter_row)
 root.move_child(filter_row,view_row.get_index()+1)
 for control in [missing_only,missing_type,result_sort]:control.reparent(filter_row)
 review_begin=LineEdit.new()
 review_end=LineEdit.new()
 for input in [review_begin,review_end]:
  input.custom_minimum_size.x=110
  input.max_length=32
  filter_row.add_child(input)
 review_begin.placeholder_text="표시 시작 STA"
 review_end.placeholder_text="표시 끝 STA"
 var apply_range=Button.new()
 apply_range.text="목록 범위 적용"
 apply_range.pressed.connect(apply_review_range)
 filter_row.add_child(apply_range)
 var reset_filter=Button.new()
 reset_filter.text="목록 필터 초기화"
 reset_filter.pressed.connect(reset_review_filters)
 filter_row.add_child(reset_filter)
 collected_only=CheckBox.new()
 collected_only.text="담은 STA만 표시"
 filter_row.add_child(collected_only)
 uncollected_only=CheckBox.new()
 uncollected_only.text="안 담은 STA만 표시"
 filter_row.add_child(uncollected_only)
 collected_only.toggled.connect(func(enabled):
  if enabled:uncollected_only.set_pressed_no_signal(false)
  render_result())
 uncollected_only.toggled.connect(func(enabled):
  if enabled:collected_only.set_pressed_no_signal(false)
  render_result())
 csv_dialog.filters=PackedStringArray(["*.dxf ; Cross-section layout DXF"])
 hint.text="기본: 구간 양 끝+정규 측점+추가 STA / 추가 STA만 출력: 입력한 위치만 · 도면 단위 m · H:V=1:1 · 원지반/설계 별도 레이어
2D 도면 배치이며 지도/EPSG 좌표 아님 · 결측은 선 끊기 · CAD 가져오기 단위 m 지정"

func number(parent,title,value,minimum,maximum,step):
 var label=Label.new()
 label.text=title
 parent.add_child(label)
 var spin=SpinBox.new()
 spin.min_value=minimum
 spin.max_value=maximum
 spin.step=step
 spin.value=value
 spin.value_changed.connect(func(_value):invalidate())
 parent.add_child(spin)
 return spin

func full_range():
 var state=snapshot_provider.call()
 begin_input.text="0"
 end_input.text=str(state.length)
 range_length=state.length
 invalidate()

func add_current_station():
 var state=snapshot_provider.call()
 var station=state.station
 var begin=CrossDxf.parse_station(begin_input.text)
 var finish=state.length if end_input.text==str(state.length) else CrossDxf.parse_station(end_input.text)
 if not is_finite(begin) or not is_finite(finish) or begin<0 or finish>state.length or finish-begin<1:
  status.text="유효한 출력 구간을 먼저 지정하세요."
  return
 if not is_finite(station) or station<begin or station>finish:
  status.text="현재 STA가 출력 구간 밖입니다."
  return
 var parsed=CrossDxf.parse_extra(extra_input.text)
 if not parsed.ok:
  status.text=parsed.error
  return
 if parsed.stations.size()>=100:
  status.text="추가 STA는 최대 100개입니다."
  return
 extra_input.text+=(", " if not extra_input.text.strip_edges().is_empty() else "")+str(station)
 invalidate()

func input_signature():
 return PackedStringArray([begin_input.text,end_input.text,str(interval.value),str(reach.value),str(lateral_step.value),str(columns.value),extra_input.text,str(include_boundaries.button_pressed),str(grid_enabled.button_pressed),str(grid_interval.value),str(extras_only.button_pressed),str(chainage_labels.button_pressed),str(label_decimals.value),str(text_height_input.value),str(number_sections.button_pressed),str(common_datum_enabled.button_pressed),str(common_datum_input.value),str(export_ground.button_pressed),str(export_design.button_pressed),str(export_axes.button_pressed)])

func open_export():
 if range_length!=snapshot_provider.call().length:full_range()
 popup_centered(Vector2i(1250,650))

func start_calculation():
 if worker!=null:
  status.text="이전 산출 종료 후 다시 산출하세요."
  return
 var state=snapshot_provider.call()
 invalidate()
 var begin=CrossDxf.parse_station(begin_input.text)
 var finish=state.length if end_input.text==str(state.length) else CrossDxf.parse_station(end_input.text)
 if not is_finite(begin) or not is_finite(finish):
  status.text="시작·끝 STA를 미터 또는 km+m 형식으로 입력하세요."
  return
 var bounds={"begin":begin,"end":finish}
 requested_inputs=input_signature()
 requested_revision=state.revision
 requested_generation=generation
 status.text="횡단 DXF 산출 중 · 최대 500횡단 / 전체 100000표본"
 worker=Thread.new()
 if worker.start(CrossDxf.calculate_job.bind(state.snapshot,interval.value,reach.value,lateral_step.value,int(columns.value),bounds,extra_input.text,include_boundaries.button_pressed,grid_interval.value if grid_enabled.button_pressed else 0.0,extras_only.button_pressed,chainage_labels.button_pressed,int(label_decimals.value),text_height_input.value,number_sections.button_pressed,common_datum_input.value if common_datum_enabled.button_pressed else null,export_ground.button_pressed,export_design.button_pressed,export_axes.button_pressed))!=OK:
  worker=null
  status.text="작업 스레드를 시작하지 못했습니다."

func _process(_delta):
 if worker==null or worker.is_alive():return
 var completed=worker.wait_to_finish()
 worker=null
 if requested_revision!=revision_provider.call() or requested_generation!=generation or requested_inputs!=input_signature():
  status.text="설계/DEM/조건 변경 전 횡단 도면을 버렸습니다. 다시 산출하세요."
  return
 if not completed.ok:
  status.text="횡단 DXF 실패: "+str(completed.get("error","unknown"))
  return
 result=completed
 result_revision=requested_revision
 csv_button.disabled=false
 copy_button.disabled=false
 report_button.disabled=false
 result_csv_button.disabled=false
 status.text="%d횡단 / %d표본 · 원지반 결측 %d · %.1fms" % [result.sections.size(),result.samples,result.missing,result.ms]
 render_result()

func render_result():
 if result.is_empty():return
 var selected_station=row_stations.get(table.get_caret_line(),null)
 if requested_inputs!=input_signature() or result_revision!=revision_provider.call():
  invalidate()
  return
 var lines=PackedStringArray(["주요 경계 %s · 경계 포함 횡단 %d개" % ["포함" if result.include_boundaries else "제외",result.boundary_sections],"추가 STA 입력 %d개 · 중복 병합 후 총 %d횡단" % [result.extra_requested,result.sections.size()],"출력 STA %.3f~%.3fm · 구간 길이 %.3fm · 원래 STA 유지" % [result.begin,result.end,result.end-result.begin],"DXF R12 ASCII / H:V 1:1 / Z=0 배치 / CAD 단위 m", "녹색 KROAD_SEC_GROUND / 노랑 KROAD_SEC_DESIGN", "회색 KROAD_SEC_AXIS / 흰색 KROAD_SEC_TEXT", "DATUM: 각 횡단 기준표고 · Y좌표=배치기준+표고−DATUM", "결측은 선을 끊고 단독 유효 표본은 POINT · 사면 폐합/수량 계산 없음", "", "STA(m) | DATUM(m) | 원지반/설계 결측 | 원지반/설계 도형 조각 | 원지반/설계 유효(%)"])
 var visible=displayed_sections()
 for section in visible:lines.append("%.3f | %.3f | %d / %d | %d / %d | %.1f / %.1f" % [section.station,section.datum,section.ground_missing,section.design_missing,section.ground_runs,section.design_runs,valid_percent(section.ground_missing,result.lateral_count),valid_percent(section.design_missing,result.lateral_count)])
 if result.grid_step>0:lines.insert(0,"격자 %.2fm · %d선 · GRID/GRID_TEXT 별도 레이어 · 눈금=실제 표고" % [result.grid_step,result.grid_lines])
 if result.extras_only:lines.insert(0,"추가 STA만 출력 · 구간 양 끝/정규 측점/주요 경계 자동 추가 없음")
 lines.insert(0,"출력선: 원지반 %s / 설계선 %s / 축선 %s" % [on_off(export_ground.button_pressed),on_off(export_design.button_pressed),on_off(export_axes.button_pressed)])
 lines.insert(1,"STA 표기: %s · 소수 %d자리 · 횡단 번호 %s" % ["km+m" if chainage_labels.button_pressed else "m",int(label_decimals.value),on_off(number_sections.button_pressed)])
 lines.insert(2,"글자 높이: %s · DATUM: %s" % ["자동" if text_height_input.value==0 else "%.2fm" % text_height_input.value,"공통 %.3fm" % common_datum_input.value if common_datum_enabled.button_pressed else "횡단별 자동"])
 lines.insert(3,"반폭 %.2fm · 횡단 간격 %.2fm · 배치 %d열 · 결측 통계는 원지반/설계 전체 기준" % [result.half,result.lateral_step,result.columns])
 lines.insert(0,missing_summary(result.sections,result.lateral_count))
 lines.insert(0,coverage_summary(result.sections,result.lateral_count))
 lines.insert(0,coverage_summary(visible,result.lateral_count,"표시"))
 lines.insert(0,missing_ranges_summary(result.sections))
 if not review_range.is_empty():lines.insert(0,"목록 STA 범위 %.3f~%.3fm · DXF 출력 범위와 별도" % [review_range.begin,review_range.end])
 lines.insert(0,"정렬: "+result_sort.get_item_text(result_sort.selected))
 lines.insert(0,"목록: %s · 표시 %d / 전체 %d횡단 · DXF는 전체 횡단 출력" % ["결측만 / "+missing_type.get_item_text(missing_type.selected) if missing_only.button_pressed else "전체",visible.size(),result.sections.size()])
 full_report_text="\n".join(lines)
 if details_only.button_pressed:
  var header=lines.find("STA(m) | DATUM(m) | 원지반/설계 결측 | 원지반/설계 도형 조각 | 원지반/설계 유효(%)")
  lines=lines.slice(header)
 if collected_only.button_pressed:lines.insert(0,"목록 필터: 담은 STA만 표시")
 if uncollected_only.button_pressed:lines.insert(0,"목록 필터: 안 담은 STA만 표시")
 selected_summary.text="선택 횡단: 없음"
 setting_table=true
 row_stations.clear()
 var first_row="\n".join(lines).split("\n").find("STA(m) | DATUM(m) | 원지반/설계 결측 | 원지반/설계 도형 조각 | 원지반/설계 유효(%)")+1
 for i in range(visible.size()):row_stations[first_row+i]=visible[i].station
 table.text="\n".join(lines)
 var restored=false
 if selected_station!=null:
  for row in row_stations:
   if row_stations[row]==selected_station:
    table.set_caret_line(row)
    table.center_viewport_to_caret()
    restored=true
    break
 if not restored:table.set_caret_line(0)
 setting_table=false
 recalculate_selected_button.disabled=not restored
 collection_button.disabled=not restored
 collect_displayed_button.disabled=visible.is_empty()
 update_collection_button()
 if restored:select_row(false)
 recalculate_review_button.disabled=visible.is_empty() or visible.size()>100
 for button in navigation_buttons:button.disabled=row_stations.is_empty()


func export_csv(path):
 if result.is_empty() or requested_inputs!=input_signature():
  invalidate()
  return false
 return super.export_csv(path)


func reset_settings():
 collection_redo_history.clear()
 collection_undo_history.clear()
 collected_only.set_pressed_no_signal(false)
 uncollected_only.set_pressed_no_signal(false)
 collected_stations.clear()
 update_collection_button()
 review_range={}
 review_begin.text=""
 review_end.text=""
 result_sort.select(0)
 missing_type.select(0)
 missing_type.disabled=true
 search_input.text=""
 missing_only.button_pressed=false
 interval.value=1000
 reach.value=100
 lateral_step.value=2
 columns.value=3
 grid_enabled.button_pressed=false
 grid_interval.value=10
 grid_interval.editable=false
 include_boundaries.button_pressed=false
 chainage_labels.button_pressed=false
 label_decimals.value=3
 extras_only.button_pressed=false
 interval.editable=true
 include_boundaries.disabled=false
 extra_input.text=""
 text_height_input.value=0
 number_sections.button_pressed=false
 common_datum_enabled.button_pressed=false
 common_datum_input.value=0
 common_datum_input.editable=false
 export_ground.button_pressed=true
 export_design.button_pressed=true
 export_axes.button_pressed=true
 full_range()
 status.text="출력 설정을 기본값으로 초기화했습니다. 다시 산출하세요."


func on_off(enabled):
 return "켜짐" if enabled else "꺼짐"


func invalidate():
 if collect_displayed_button!=null:collect_displayed_button.disabled=true
 if collection_button!=null:collection_button.disabled=true
 if apply_collection_button!=null:apply_collection_button.disabled=true
 if recalculate_selected_button!=null:recalculate_selected_button.disabled=true
 if recalculate_review_button!=null:recalculate_review_button.disabled=true
 full_report_text=""
 if selected_summary!=null:selected_summary.text="선택 횡단: 없음"
 for button in navigation_buttons:button.disabled=true
 row_stations.clear()
 super.invalidate()
 if collection_picker!=null:update_collection_button()
 if copy_button!=null:copy_button.disabled=true
 if report_button!=null:report_button.disabled=true
 if result_csv_button!=null:result_csv_button.disabled=true

func result_text(include_summary=false):
 if result.is_empty() or worker!=null or requested_inputs!=input_signature() or result_revision!=revision_provider.call():
  invalidate()
  return ""
 return full_report_text if include_summary else table.text

func copy_result():
 var content=result_text()
 if content.is_empty():return false
 DisplayServer.clipboard_set(content)
 status.text="산출 결과를 클립보드에 복사했습니다."
 return true


func save_report(path):
 var content=result_text(report_include_summary.button_pressed)
 if content.is_empty():return false
 if not write_text_file(path,content+"\n"):
  status.text="결과 TXT 저장에 실패했습니다."
  return false
 status.text="결과 TXT 저장 완료: "+path
 return true


static func write_text_file(path: String, content: String) -> bool:
 var temporary=path+".tmp_"+str(Time.get_ticks_usec())
 var file=FileAccess.open(temporary,FileAccess.WRITE)
 if file==null:return false
 file.store_string(content)
 file.flush()
 var error=file.get_error()
 file.close()
 if error!=OK or DirAccess.rename_absolute(temporary,path)!=OK:
  DirAccess.remove_absolute(temporary)
  return false
 return true



static func missing_summary(sections,lateral_count):
 var affected=0
 var ground=0
 var design=0
 var ground_empty=0
 var design_empty=0
 var stations=[]
 for section in sections:
  ground+=section.ground_missing
  design+=section.design_missing
  if section.ground_missing>=lateral_count:ground_empty+=1
  if section.design_missing>=lateral_count:design_empty+=1
  if section.ground_missing>0 or section.design_missing>0:
   affected+=1
   if stations.size()<10:stations.append("%.3f" % section.station)
 if affected==0:return "결측 검사: 모든 횡단의 원지반·설계 표본 유효"
 return "결측 경고: %d/%d횡단 · 원지반 %d / 설계 %d표본 · 전체 결측 횡단 원지반 %d / 설계 %d\n결측 STA(m): %s%s · DEM 범위·원본 결측·설계 유효 범위를 확인하세요." % [affected,sections.size(),ground,design,ground_empty,design_empty,", ".join(stations)," 외 %d개" % (affected-10) if affected>10 else ""]


func select_row(navigate=true):
 if setting_table or result.is_empty():return
 if requested_inputs!=input_signature() or result_revision!=revision_provider.call():
  invalidate()
  return
 var row=table.get_caret_line()
 recalculate_selected_button.disabled=not row_stations.has(row)
 collection_button.disabled=recalculate_selected_button.disabled
 if row_stations.has(row):
  var station=row_stations[row]
  for section in result.sections:
   if section.station==station:
    selected_summary.text="선택 STA %.3fm · DATUM %.3fm · 원지반 결측 %d/%d · 설계 결측 %d/%d · 도형 조각 %d/%d" % [station,section.datum,section.ground_missing,result.lateral_count,section.design_missing,result.lateral_count,section.ground_runs,section.design_runs]
    selected_summary.text+=" · 유효 원지반 %.1f%% / 설계 %.1f%%" % [valid_percent(section.ground_missing,result.lateral_count),valid_percent(section.design_missing,result.lateral_count)]
    break
  if navigate:station_selected.emit(station)
 else:selected_summary.text="선택 횡단: 없음"


func move_result(direction):
 if result_text().is_empty() or row_stations.is_empty():return false
 var rows=row_stations.keys()
 rows.sort()
 var index=rows.find(table.get_caret_line())
 if index<0:index=0 if direction>0 else rows.size()-1
 else:index=posmod(index+direction,rows.size())
 setting_table=true
 table.set_caret_line(rows[index])
 table.center_viewport_to_caret()
 setting_table=false
 select_row()
 return true


func find_result():
 if result_text().is_empty() or row_stations.is_empty():return false
 var target=CrossDxf.parse_station(search_input.text)
 if not is_finite(target):
  status.text="검색 STA에 0 이상의 미터 값 또는 1+234.567 형식을 입력하세요."
  return false
 var rows=row_stations.keys()
 rows.sort()
 var best=rows[0]
 for row in rows:
  if abs(row_stations[row]-target)<abs(row_stations[best]-target) or (abs(row_stations[row]-target)==abs(row_stations[best]-target) and row_stations[row]<row_stations[best]):best=row
 setting_table=true
 table.set_caret_line(best)
 table.center_viewport_to_caret()
 setting_table=false
 select_row()
 status.text="검색 %.3fm → 표시 목록의 가장 가까운 STA %.3fm" % [target,row_stations[best]]
 return true


func find_current_result():
 if result_text().is_empty() or row_stations.is_empty():return false
 var station=snapshot_provider.call().station
 if not is_finite(station) or station<0:return false
 search_input.text=str(station)
 return find_result()


static func matches_missing(section,lateral_count,mode):
 if mode>=4 and mode<=7:
  var threshold=[50.0,75.0,90.0,100.0][mode-4]
  return min(valid_percent(section.ground_missing,lateral_count),valid_percent(section.design_missing,lateral_count))<threshold
 match mode:
  1:return section.ground_missing>0
  2:return section.design_missing>0
  3:return section.ground_missing>=lateral_count or section.design_missing>=lateral_count
 return section.ground_missing>0 or section.design_missing>0


func preset_controls():
 return {"interval":interval,"reach":reach,"lateral_step":lateral_step,"columns":columns,"grid_interval":grid_interval,"label_decimals":label_decimals,"text_height":text_height_input,"datum":common_datum_input,"grid":grid_enabled,"boundaries":include_boundaries,"chainage":chainage_labels,"number":number_sections,"common_datum":common_datum_enabled,"ground":export_ground,"design":export_design,"axes":export_axes}

func save_preset(path="user://section-export.cfg"):
 var config=ConfigFile.new()
 config.set_value("format","version",1)
 var controls=preset_controls()
 for key in controls:
  var control=controls[key]
  config.set_value("settings",key,control.value if control is SpinBox else control.button_pressed)
 config.set_value("view","font_size",table.get_theme_font_size("font_size"))
 config.set_value("view","wrap",wrap_results.button_pressed)
 config.set_value("view","collapsed",collapse_button.button_pressed)
 var temporary=path+".tmp"
 if config.save(temporary)!=OK or DirAccess.rename_absolute(temporary,path)!=OK:
  DirAccess.remove_absolute(temporary)
  status.text="출력 설정 저장 실패"
  return false
 status.text="출력 설정 저장 완료"
 return true

func load_preset(path="user://section-export.cfg"):
 var config=ConfigFile.new()
 if config.load(path)!=OK:
  status.text="저장된 출력 설정을 읽지 못했습니다."
  return false
 var version=config.get_value("format","version",null)
 if typeof(version)!=TYPE_INT or version!=1:
  status.text="저장된 출력 설정을 읽지 못했습니다."
  return false
 var controls=preset_controls()
 for key in controls:
  var value=config.get_value("settings",key,null)
  var control=controls[key]
  if control is SpinBox:
   if not (typeof(value) in [TYPE_INT,TYPE_FLOAT]) or not is_finite(value) or value<control.min_value or value>control.max_value:
    status.text="출력 설정 값 오류: "+key
    return false
   if control.step>0 and abs(value/control.step-round(value/control.step))>0.000001:
    status.text="출력 설정 입력 간격 오류: %s (간격 %s)" % [key,str(control.step)]
    return false
  elif typeof(value)!=TYPE_BOOL:
   status.text="출력 설정 값 오류: "+key
   return false
 if not config.get_value("settings","ground") and not config.get_value("settings","design"):
  status.text="원지반·설계선 중 하나 이상 선택해야 합니다."
  return false
 var font_size=config.get_value("view","font_size",table.get_theme_font_size("font_size"))
 var wrap=config.get_value("view","wrap",wrap_results.button_pressed)
 var collapsed=config.get_value("view","collapsed",collapse_button.button_pressed)
 if typeof(font_size)!=TYPE_INT or font_size<10 or font_size>30 or typeof(wrap)!=TYPE_BOOL or typeof(collapsed)!=TYPE_BOOL:
  status.text="결과 화면 보기 설정 값 오류"
  return false
 for key in controls:
  var control=controls[key]
  var value=config.get_value("settings",key)
  if control is SpinBox:control.value=value
  else:control.button_pressed=value
 grid_interval.editable=grid_enabled.button_pressed
 common_datum_input.editable=common_datum_enabled.button_pressed
 invalidate()
 set_result_font(font_size)
 wrap_results.button_pressed=wrap
 collapse_button.button_pressed=collapsed
 status.text="출력 설정을 불러왔습니다. 범위·추가 STA 확인 후 다시 산출하세요."
 return true


func set_settings_collapsed(collapsed):
 for row in settings_rows:row.visible=not collapsed
 collapse_button.text="설정 펼치기" if collapsed else "설정 접기"


func set_result_font(size):
 table.add_theme_font_size_override("font_size",clampi(size,10,30))


func handle_result_input(event):
 if event is InputEventMouseButton and event.pressed and event.ctrl_pressed and not event.alt_pressed and not event.shift_pressed:
  if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   set_result_font(table.get_theme_font_size("font_size")+(2 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -2))
   return true
 if event is InputEventKey and event.pressed and not event.echo:
  if event.ctrl_pressed and not event.alt_pressed and not event.shift_pressed and event.keycode==KEY_0:
   set_result_font(default_result_font)
   return true
  if event.alt_pressed and not event.ctrl_pressed and not event.shift_pressed and event.keycode in [KEY_LEFT,KEY_RIGHT]:
   move_result(-1 if event.keycode==KEY_LEFT else 1)
   return true
 return false


func save_result_csv(path):
 if result_text().is_empty():return false
 var temporary=path+".tmp"
 var file=FileAccess.open(temporary,FileAccess.WRITE)
 if file==null:
  status.text="결과 CSV 파일을 열지 못했습니다."
  return false
 file.store_buffer(PackedByteArray([239,187,191]))
 file.store_csv_line(PackedStringArray(["station_m","datum_m","samples_per_section","ground_missing","design_missing","ground_runs","design_runs","list_filter","ground_valid_pct","design_valid_pct"]))
 var filter_name=missing_type.get_item_text(missing_type.selected) if missing_only.button_pressed else "전체"
 if collected_only.button_pressed:filter_name+=" / 담은 STA만"
 if uncollected_only.button_pressed:filter_name+=" / 안 담은 STA만"
 if not review_range.is_empty():filter_name+="; STA %.9f~%.9f" % [review_range.begin,review_range.end]
 for section in displayed_sections():
  file.store_csv_line(PackedStringArray([str(section.station),str(section.datum),str(result.lateral_count),str(section.ground_missing),str(section.design_missing),str(section.ground_runs),str(section.design_runs),filter_name,str(valid_percent(section.ground_missing,result.lateral_count)),str(valid_percent(section.design_missing,result.lateral_count))]))
 file.flush()
 var error=file.get_error()
 file.close()
 if error!=OK or DirAccess.rename_absolute(temporary,path)!=OK:
  DirAccess.remove_absolute(temporary)
  status.text="결과 CSV 저장 실패"
  return false
 status.text="결과 CSV 저장 완료: "+path
 return true


static func valid_percent(missing,total):
 return 0.0 if total<=0 else 100.0*(total-missing)/total


func displayed_sections():
 var visible=result.sections.filter(func(section):return not missing_only.button_pressed or matches_missing(section,result.lateral_count,missing_type.selected))
 if not review_range.is_empty():visible=visible.filter(func(section):return section.station>=review_range.begin and section.station<=review_range.end)
 if collected_only.button_pressed:
  visible=visible.filter(func(section):return collected_stations.has(section.station))
 if uncollected_only.button_pressed:
  visible=visible.filter(func(section):return not collected_stations.has(section.station))
 return sorted_sections(visible,result_sort.selected)

static func sorted_sections(sections,mode):
 var ordered=sections.duplicate()
 ordered.sort_custom(func(a,b):
  if mode>0:
   var key="ground_missing" if mode==1 else "design_missing"
   if a[key]!=b[key]:return a[key]>b[key]
  return a.station<b.station)
 return ordered


static func coverage_summary(sections,total,scope="전체"):
 if sections.is_empty():return scope+" 유효 비율: 산출 횡단 없음"
 var ground_sum=0.0
 var design_sum=0.0
 var ground_min=100.0
 var design_min=100.0
 for section in sections:
  var ground=valid_percent(section.ground_missing,total)
  var design=valid_percent(section.design_missing,total)
  ground_sum+=ground
  design_sum+=design
  ground_min=min(ground_min,ground)
  design_min=min(design_min,design)
 return "%s %d횡단 유효 표본 비율 · 원지반 평균 %.1f%% / 최저 %.1f%% · 설계 평균 %.1f%% / 최저 %.1f%% (%s 기준)" % [scope,sections.size(),ground_sum/sections.size(),ground_min,design_sum/sections.size(),design_min,"필터 전 전체" if scope=="전체" else "현재 필터 목록"]


func find_worst_result(ground):
 if result_text().is_empty() or row_stations.is_empty():return false
 var ordered=sorted_sections(displayed_sections(),1 if ground else 2)
 var worst=ordered[0]
 for row in row_stations:
  if row_stations[row]==worst.station:
   setting_table=true
   table.set_caret_line(row)
   table.center_viewport_to_caret()
   setting_table=false
   select_row()
   status.text="표시 목록 기준 %s 유효 최저 STA %.3fm · %.1f%%" % ["원지반" if ground else "설계",worst.station,valid_percent(worst.ground_missing if ground else worst.design_missing,result.lateral_count)]
   return true
 return false


static func missing_ranges(sections):
 var ordered=sections.duplicate()
 ordered.sort_custom(func(a,b):return a.station<b.station)
 var ranges=[]
 var active={}
 for section in ordered:
  if section.ground_missing>0 or section.design_missing>0:
   if active.is_empty():active={"begin":section.station,"end":section.station,"count":0}
   active.end=section.station
   active.count+=1
  elif not active.is_empty():
   ranges.append(active)
   active={}
 if not active.is_empty():ranges.append(active)
 return ranges

static func missing_ranges_summary(sections):
 var ranges=missing_ranges(sections)
 if ranges.is_empty():return "연속 결측 측점 묶음: 없음"
 var labels=[]
 for i in range(mini(5,ranges.size())):
  var group=ranges[i]
  labels.append("%.3f~%.3fm (%d횡단)" % [group.begin,group.end,group.count])
 return "연속 결측 측점 묶음 %d개: %s%s · STA 순 인접 산출 횡단 기준, 측점 사이 지형은 미검사" % [ranges.size(),", ".join(labels)," 외 %d개" % (ranges.size()-5) if ranges.size()>5 else ""]


func apply_review_range():
 var begin=review_begin.text.strip_edges()
 var finish=review_end.text.strip_edges()
 if begin.is_empty() and finish.is_empty():
  review_range={}
 else:
  var begin_m=CrossDxf.parse_station(begin)
  var end_m=CrossDxf.parse_station(finish)
  if not is_finite(begin_m) or not is_finite(end_m) or begin_m>end_m:
   status.text="시작·끝 STA를 미터 또는 km+m 형식으로 입력하세요 (시작 ≤ 끝). 두 칸을 비우면 전체입니다."
   return false
  review_range={"begin":begin_m,"end":end_m}
 render_result()
 return true


func reset_review_filters():
 collected_only.set_pressed_no_signal(false)
 uncollected_only.set_pressed_no_signal(false)
 missing_only.set_pressed_no_signal(false)
 missing_type.select(0)
 missing_type.disabled=true
 result_sort.select(0)
 review_range={}
 review_begin.text=""
 review_end.text=""
 render_result()
 if not result.is_empty():status.text="목록 필터를 초기화했습니다. 전체 결과를 STA 순으로 표시합니다."


func recalculate_review():
 if result_text().is_empty():return false
 var sections=sorted_sections(displayed_sections(),0)
 if sections.is_empty() or sections.size()>100:return false
 return recalculate_stations(sections.map(func(section):return section.station))

func recalculate_selected():
 if result_text().is_empty():return false
 var row=table.get_caret_line()
 if not row_stations.has(row):return false
 return recalculate_stations([row_stations[row]])

static func format_station_list(station_values,separator: String=", "):
 var stations=PackedStringArray()
 for station in station_values:
  stations.append(JSON.stringify(station,"",true,true))
 return separator.join(stations)

func recalculate_stations(station_values):
 var station_list=format_station_list(station_values)
 if station_list.length()>extra_input.max_length:
  status.text="STA 목록이 입력 가능한 길이를 넘었습니다."
  return false
 extra_input.text=station_list
 extras_only.button_pressed=true
 start_calculation()
 return worker!=null


func update_collection_button():
 if collection_revision!=revision_provider.call():
  collected_stations.clear()
  collection_undo_history.clear()
  collection_redo_history.clear()
 redo_collection_button.text="STA 편집 다시 실행 (%d)" % collection_redo_history.size()
 redo_collection_button.disabled=collection_redo_history.is_empty()
 undo_collection_button.text="STA 편집 되돌리기 (%d)" % collection_undo_history.size()
 undo_collection_button.disabled=collection_undo_history.is_empty()
 apply_collection_button.text="담은 STA 재산출 (%d)" % collected_stations.size()
 apply_collection_button.disabled=collected_stations.is_empty() or result.is_empty()
 var selected_index=collection_picker.selected
 collection_picker.clear()
 var empty=collected_stations.is_empty()
 sort_collection_button.disabled=collected_stations.size()<2
 if empty:
  collection_picker.add_item("담은 STA 없음")
 else:
  for station in collected_stations:
   collection_picker.add_item(JSON.stringify(station,"",true,true)+" m")
 collection_picker.select(clampi(selected_index,0,collection_picker.item_count-1))
 var has_visible_match=false
 if not empty and not result.is_empty():
  for station in row_stations.values():
   if collected_stations.has(station):
    has_visible_match=true
    break
 remove_displayed_button.disabled=not has_visible_match
 copy_collection_button.disabled=empty
 copy_collection_column_button.disabled=empty
 save_collection_button.disabled=empty
 update_collection_move_buttons()
 collection_picker.disabled=empty
 remove_collection_button.disabled=empty
 collection_jump_button.disabled=empty

func remove_collected_station():
 var index=collection_picker.selected
 if index<0 or index>=collected_stations.size():return
 remember_collection()
 collected_stations.remove_at(index)
 refresh_collection_view()


func collect_selected_station():
 if result_text().is_empty():return false
 var row=table.get_caret_line()
 if not row_stations.has(row):return false
 var station=row_stations[row]
 if collected_stations.has(station):
  status.text="이미 담은 STA입니다."
  return false
 if collected_stations.size()>=100:
  status.text="STA는 최대 100개까지 담을 수 있습니다."
  return false
 collection_revision=result_revision
 remember_collection()
 collected_stations.append(station)
 refresh_collection_view()
 status.text="STA %.3fm을 담았습니다." % station
 return true

func calculate_collection():
 if result_text().is_empty() or collected_stations.is_empty():return false
 for station in collected_stations:
  if station<result.begin or station>result.end:
   status.text="출력 구간 밖에 담은 STA가 있습니다. 구간을 확인하거나 목록을 비우세요."
   return false
 return recalculate_stations(collected_stations)


func jump_to_collected_station():
 if collection_revision!=revision_provider.call():
  update_collection_button()
  return false
 var index=collection_picker.selected
 if index<0 or index>=collected_stations.size():return false
 var station=collected_stations[index]
 station_selected.emit(station)
 status.text="담은 STA %.3fm으로 이동했습니다." % station
 return true


func collect_displayed_stations():
 if result_text().is_empty():return false
 var additions: Array[float]=[]
 for section in displayed_sections():
  if not collected_stations.has(section.station):
   additions.append(section.station)
 if additions.is_empty():
  status.text="새로 담을 표시 STA가 없습니다."
  return false
 if collected_stations.size()+additions.size()>100:
  status.text="담은 STA가 100개를 넘습니다. 필터 범위를 좁혀 주세요."
  return false
 collection_revision=result_revision
 remember_collection()
 collected_stations.append_array(additions)
 refresh_collection_view()
 status.text="표시 STA %d개를 담았습니다." % additions.size()
 return true


func remove_displayed_stations():
 if result_text().is_empty():return false
 var visible_stations={}
 for section in displayed_sections():
  visible_stations[section.station]=true
 var previous_count=collected_stations.size()
 var remaining=collected_stations.filter(func(station):return not visible_stations.has(station))
 var removed=previous_count-remaining.size()
 if removed==0:return false
 remember_collection()
 collected_stations.assign(remaining)
 refresh_collection_view()
 status.text="담은 목록에서 표시 STA %d개를 뺐습니다." % removed
 return true


func refresh_collection_view():
 if (collected_only.button_pressed or uncollected_only.button_pressed) and not result.is_empty():
  render_result()
 else:
  update_collection_button()


func copy_collected_stations(separator: String=", "):
 update_collection_button()
 if collected_stations.is_empty():return false
 DisplayServer.clipboard_set(format_station_list(collected_stations,separator))
 status.text="담은 STA %d개를 복사했습니다." % collected_stations.size()
 return true


func paste_collected_stations(content, replace_list: bool=false):
 var prepared=prepare_station_import(content,replace_list)
 if prepared.is_empty():return false
 return apply_station_import(prepared)


func prepare_station_import(content: String, replace_list: bool, file_preview: bool=false) -> Dictionary:
 if result_text().is_empty():
  status.text="횡단을 산출한 뒤 STA 목록을 가져오세요."
  return {}
 var additions: Array[float]=[]
 var first_locations: Dictionary={}
 var duplicates=PackedStringArray()
 var errors=PackedStringArray()
 var lines=content.split("\n")
 var input_count=0
 for index in range(lines.size()):
  var line=lines[index]
  if line.strip_edges().is_empty():continue
  var fields=line.replace("\t",",").split(",")
  for column in range(fields.size()):
   var token=fields[column]
   input_count+=1
   if input_count>100:
    if file_preview:
     errors.append("%d번째 줄, %d번째 열: 파일당 최대 100개 STA까지 검증할 수 있습니다." % [index+1,column+1])
     return {"errors":errors}
    status.text="한 번에 최대 100개 STA를 붙여넣을 수 있습니다."
    return {}
   var station=CrossDxf.parse_station(token)
   var error=""
   if not is_finite(station):
    error="STA를 미터 값 또는 km+m 형식으로 입력하세요."
   elif station<result.begin or station>result.end:
    error="출력 구간 밖 STA가 있습니다."
   if not error.is_empty():
    var detail="%d번째 줄, %d번째 열: %s" % [index+1,column+1,error]
    if not file_preview:
     status.text=detail
     return {}
    errors.append("%s  |  입력값 %s" % [detail,JSON.stringify(token)])
    continue
   var already_collected=not replace_list and collected_stations.has(station)
   var location="%d줄 %d열" % [index+1,column+1]
   var first_location=first_locations.get(station,"")
   if first_location.is_empty():first_locations[station]=location
   if already_collected or not first_location.is_empty():
    var reason="이미 담은 STA" if already_collected else "파일 내 중복"
    if not first_location.is_empty():reason+=" (최초 %s)" % first_location
    duplicates.append("%s  |  %s  |  %s" % [location,token.strip_edges(),reason])
    continue
   additions.append(station)
 if not errors.is_empty():return {"errors":errors}
 var show_skipped=file_preview and not duplicates.is_empty()
 if additions.is_empty() and not show_skipped:
  status.text="추가 0개 · 중복 %d개 건너뜀" % duplicates.size() if not duplicates.is_empty() else "붙여넣을 STA가 없습니다."
  return {}
 var append_total=collected_stations.size()+additions.size()
 if not replace_list and append_total>100:
  var limit_message="담은 STA는 최대 100개입니다."
  if file_preview:
   var counts="현재 %d개 + 신규 %d개 = %d개" % [collected_stations.size(),additions.size(),append_total]
   return {"errors":PackedStringArray([counts,limit_message]),"append_over_limit":true}
  status.text=limit_message
  return {}
 var same_replacement=replace_list and collected_stations==additions
 if same_replacement and not file_preview:
  status.text="파일의 STA 목록이 현재 목록과 같습니다."
  return {}
 var action_label="교체" if replace_list else "추가"
 var no_changes=additions.is_empty() or same_replacement
 var summary="%s %d개 · 중복 %d개 건너뜀" % [action_label,additions.size(),duplicates.size()]
 if no_changes:
  summary="목록 변경 없음"
  if not duplicates.is_empty():summary+=" · 중복 %d개 건너뜀" % duplicates.size()
 return {"additions":additions,"replace_list":replace_list,"summary":summary,"duplicates":duplicates,"no_changes":no_changes}


func apply_station_import(prepared: Dictionary) -> bool:
 var additions=prepared.additions
 var replace_list=prepared.replace_list
 collection_revision=result_revision
 remember_collection()
 if replace_list:collected_stations.clear()
 collected_stations.append_array(additions)
 refresh_collection_view()
 status.text=prepared.summary
 return true


func remember_collection():
 collection_redo_history.clear()
 collection_undo_history.append(collected_stations.duplicate())

 if collection_undo_history.size()>COLLECTION_HISTORY_LIMIT:
  collection_undo_history.pop_front()

func undo_collection_edit():
 if collection_revision!=revision_provider.call() or collection_undo_history.is_empty():
  update_collection_button()
  return false
 collection_redo_history.append(collected_stations.duplicate())
 collected_stations.assign(collection_undo_history.pop_back())
 refresh_collection_view()
 status.text="마지막 STA 목록 편집을 되돌렸습니다."
 return true


func redo_collection_edit():
 if collection_revision!=revision_provider.call() or collection_redo_history.is_empty():
  update_collection_button()
  return false
 collection_undo_history.append(collected_stations.duplicate())
 collected_stations.assign(collection_redo_history.pop_back())
 refresh_collection_view()
 status.text="되돌린 STA 목록 편집을 다시 실행했습니다."
 return true


func sort_collected_stations():
 update_collection_button()
 var sorted=collected_stations.duplicate()
 sorted.sort()
 if sorted==collected_stations:return false
 var selected_station=collected_stations[collection_picker.selected]
 remember_collection()
 collected_stations.assign(sorted)
 refresh_collection_view()
 collection_picker.select(collected_stations.find(selected_station))
 update_collection_move_buttons()
 status.text="담은 STA를 오름차순으로 정렬했습니다."
 return true


func update_collection_move_buttons():
 var index=collection_picker.selected
 var count=collected_stations.size()
 collection_position.text="선택 %d / %d" % [index+1 if index>=0 and index<count else 0,count]
 collection_number.text=str(index+1) if index>=0 and index<count else ""
 collection_number_range.text="입력 범위 1~%d" % count if count>0 else "담은 측점 없음"
 collection_number.editable=count>0
 collection_jump_number.disabled=count==0
 collection_search.editable=count>0
 collection_search_button.disabled=count==0
 collection_current_button.disabled=count==0
 if count==0:collection_search.clear()
 collection_up.disabled=index<=0 or index>=collected_stations.size()
 collection_first.disabled=collection_up.disabled
 collection_down.disabled=index<0 or index>=collected_stations.size()-1
 collection_last.disabled=collection_down.disabled
 collection_previous.disabled=collection_up.disabled
 collection_next.disabled=collection_down.disabled
 collection_jump_first.disabled=collection_previous.disabled
 collection_jump_last.disabled=collection_next.disabled

func move_collected_station(direction):
 return move_collected_station_to(collection_picker.selected+direction)

func move_collected_station_to(target):
 if collection_revision!=revision_provider.call():
  update_collection_button()
  return false
 var index=collection_picker.selected
 if index<0 or index>=collected_stations.size() or target<0 or target>=collected_stations.size() or target==index:
  return false
 remember_collection()
 var station=collected_stations[index]
 collected_stations.remove_at(index)
 collected_stations.insert(target,station)
 refresh_collection_view()
 collection_picker.select(target)
 update_collection_move_buttons()
 return true


func step_collected_station(direction):
 return navigate_collected_station(collection_picker.selected+direction)

func navigate_collected_station(target):
 if collection_revision!=revision_provider.call():
  update_collection_button()
  return false
 if target<0 or target>=collected_stations.size():
  return false
 collection_picker.select(target)
 update_collection_move_buttons()
 return jump_to_collected_station()


func submit_collection_number(value: String):
 if not collection_number.editable:
  return
 var entered_number=value.strip_edges()
 var count=collected_stations.size()
 if not entered_number.is_valid_int() or entered_number.to_int()<1 or entered_number.to_int()>count:
  status.text="목록 번호는 1~%d 사이의 정수로 입력하세요." % count
  return
 navigate_collected_station(entered_number.to_int()-1)


func handle_collection_number_input(event: InputEvent):
 if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
  update_collection_move_buttons()
  collection_number.caret_column=collection_number.text.length()
  collection_number.accept_event()


func find_collected_station(value: String):
 if collected_stations.is_empty():return false
 var target=CrossDxf.parse_station(value)
 if not is_finite(target):
  status.text="담은 STA 검색에 0 이상의 미터 값 또는 1+234.567 형식을 입력하세요."
  return false
 return navigate_nearest_collected(target)

func find_collected_from_current():
 return navigate_nearest_collected(snapshot_provider.call().station)

func navigate_nearest_collected(target: float):
 if collected_stations.is_empty() or not is_finite(target):return false
 var best=0
 for index in range(1,collected_stations.size()):
  var distance=absf(collected_stations[index]-target)
  var best_distance=absf(collected_stations[best]-target)
  if distance<best_distance or (distance==best_distance and collected_stations[index]<collected_stations[best]):
   best=index
 var destination=collected_stations[best]
 if not navigate_collected_station(best):
  return false
 status.text="기준 STA %.3fm → 담은 STA %.3fm (측점 차이 %.3fm)" % [target,destination,absf(destination-target)]
 return true


func save_collected_stations(path: String) -> bool:
 update_collection_button()
 if collected_stations.is_empty():return false
 var content=format_station_list(collected_stations,"\n")+"\n"
 if not write_text_file(path,content):
  status.text="STA 목록을 저장하지 못했습니다."
  return false
 status.text="담은 STA %d개를 저장했습니다." % collected_stations.size()
 return true


func read_station_file(path: String) -> Variant:
 var file=FileAccess.open(path,FileAccess.READ)
 if file==null:
  status.text="STA 목록 파일을 열지 못했습니다."
  return null
 var length=file.get_length()
 if length>STATION_LIST_MAX_BYTES:
  status.text="STA 목록 파일은 64KB 이하여야 합니다."
  return null
 var bytes=file.get_buffer(length)
 if bytes.size()!=length:
  status.text="STA 목록 파일을 끝까지 읽지 못했습니다."
  return null
 return bytes.get_string_from_utf8().trim_prefix("\ufeff")


func load_collected_stations(path: String, replace_list: bool=false) -> bool:
 var content=read_station_file(path)
 if content==null:return false
 return paste_collected_stations(content,replace_list)


func preview_station_import(path: String, replace_list: bool) -> bool:
 station_import_previous_dialog=null
 station_import_preview.clear()
 var content=read_station_file(path)
 if content==null:return false
 var prepared=prepare_station_import(content,replace_list,true)
 if prepared.is_empty():return false
 var mode="교체 모드" if replace_list else "추가 모드"
 var file_context="%s · %s" % [path.get_file(),mode]
 if prepared.has("errors"):
  station_import_retry_path=path
  station_import_retry_replace=replace_list
  var append_over_limit: bool=prepared.get("append_over_limit",false)
  station_import_capacity_replace_button.visible=append_over_limit
  station_import_error_dialog.title="STA 추가 한도 초과" if append_over_limit else "STA 파일 검증 오류"
  status.text="STA 추가 한도 초과" if append_over_limit else "STA 파일 검증 오류 %d개" % prepared.errors.size()
  station_import_error_dialog.dialog_text="%s\n%s" % [file_context,status.text]
  station_import_error_list.text="\n".join(prepared.errors)
  station_import_copy_errors_button.text="오류 내역 복사"
  station_import_error_list.set_caret_line(0)
  station_import_error_list.set_caret_column(0)
  station_import_error_list.scroll_vertical=0
  station_import_error_dialog.popup_centered(Vector2i(560,340))
  return false
 var current_count=collected_stations.size()
 var final_stations: Array[float]=[]
 if not replace_list:final_stations.append_array(collected_stations)
 final_stations.append_array(prepared.additions)
 var new_stations: Array[float]=[]
 var retained_in_file_order: Array[float]=[]
 for station in prepared.additions:
  if collected_stations.has(station):
   retained_in_file_order.append(station)
  else:
   new_stations.append(station)
 station_import_preview={"prepared":prepared,"generation":generation,"stations":collected_stations.duplicate(),"final_stations":final_stations,"new_stations":new_stations,"path":path,"content":content}
 station_import_dialog.dialog_text="%s\n%s\n담은 목록 %d개 → %d개" % [file_context,prepared.summary,current_count,final_stations.size()]
 station_import_switch_mode_button.text="추가 모드로 전환" if replace_list else "교체 모드로 전환"
 var append_over_limit=replace_list and current_count+new_stations.size()>100
 station_import_switch_mode_button.disabled=append_over_limit
 station_import_switch_mode_button.tooltip_text="추가하면 담은 STA 개수가 최대 100개를 초과합니다." if append_over_limit else ""
 station_import_new_only.text="신규 STA만 보기 (%d개)" % new_stations.size()
 station_import_new_only.set_pressed_no_signal(false)
 station_import_new_only.disabled=new_stations.is_empty()
 update_station_import_list(false)
 var removed: Array[float]=[]
 station_import_order_button.hide()
 station_import_order_changed_only.set_pressed_no_signal(false)
 station_import_order_table.clear()
 if replace_list:
  var retained_in_current_order: Array[float]=[]
  for station in collected_stations:
   if prepared.additions.has(station):
    retained_in_current_order.append(station)
   else:
    removed.append(station)
  station_import_dialog.dialog_text+="\n유지 %d개 · 신규 %d개 · 제외 %d개" % [retained_in_file_order.size(),new_stations.size(),removed.size()]
  if retained_in_current_order!=retained_in_file_order:
   station_import_dialog.dialog_text+=" · 유지 STA 순서 변경"
   station_import_preview["current_order"]=retained_in_current_order
   station_import_preview["replacement_order"]=retained_in_file_order
   var current_rows=format_station_list(retained_in_current_order,"\n").split("\n")
   var replacement_rows=format_station_list(retained_in_file_order,"\n").split("\n")
   var order_root=station_import_order_table.create_item()
   for index in range(current_rows.size()):
    var row=station_import_order_table.create_item(order_root)
    row.set_text(0,str(index+1))
    row.set_text(1,current_rows[index])
    row.set_text(2,replacement_rows[index])
   station_import_order_button.show()
 station_import_removed_title.visible=replace_list
 station_import_removed_title.text="제외될 STA %d개 (m)" % removed.size() if not removed.is_empty() else "제외될 STA 없음"
 station_import_removed_list.visible=not removed.is_empty()
 station_import_removed_list.text=format_station_list(removed,"\n")
 station_import_removed_list.set_caret_line(0)
 station_import_removed_list.scroll_vertical=0
 var has_duplicates=not prepared.duplicates.is_empty()
 station_import_duplicates_row.visible=has_duplicates
 station_import_duplicates_title.text="건너뛴 중복 STA %d개" % prepared.duplicates.size()
 station_import_copy_duplicates_button.text="중복 내역 복사"
 station_import_duplicates_list.visible=has_duplicates
 station_import_duplicates_list.text="\n".join(prepared.duplicates)
 station_import_duplicates_list.set_caret_line(0)
 station_import_duplicates_list.set_caret_column(0)
 station_import_duplicates_list.scroll_vertical=0
 station_import_dialog.get_ok_button().disabled=prepared.no_changes
 var preview_height=384 if replace_list else 360
 if not removed.is_empty():preview_height+=100
 if has_duplicates:preview_height+=115
 station_import_dialog.popup_centered(Vector2i(520,preview_height))
 return true


func select_another_station_file(path: String, replace_list: bool, source: Window) -> void:
 if not source.visible:
  return
 var dialog=station_import_file_dialogs[replace_list]
 dialog.current_dir=ProjectSettings.globalize_path(path).get_base_dir()
 station_import_previous_dialog=source
 source.hide()
 dialog.popup_centered_ratio(0.7)


func restore_station_import_dialog() -> void:
 if station_import_previous_dialog==null:
  return
 station_import_previous_dialog.popup_centered.call_deferred(station_import_previous_dialog.size)
 station_import_previous_dialog=null


func reload_station_import_preview(switch_mode: bool=false) -> void:
 if not station_import_dialog.visible or station_import_preview.is_empty():
  return
 var path: String=station_import_preview.path
 var replace_list: bool=station_import_preview.prepared.replace_list
 if switch_mode:replace_list=not replace_list
 station_import_dialog.hide()
 if preview_station_import(path,replace_list):
  status.text="STA 파일 미리보기를 갱신했습니다."


func retry_station_import(show_replacement: bool=false) -> void:
 if not station_import_error_dialog.visible:
  return
 if show_replacement and not station_import_capacity_replace_button.visible:
  return
 var replace_list=show_replacement or station_import_retry_replace
 station_import_error_dialog.hide()
 if preview_station_import(station_import_retry_path,replace_list):
  status.text="STA 파일 검증을 완료했습니다."


func step_order_change(direction: int) -> void:
 var root=station_import_order_table.get_root()
 if root==null:return
 var rows=root.get_children()
 var selected=station_import_order_table.get_selected()
 var index=rows.find(selected) if selected!=null else -1
 if index<0 and direction<0:index=rows.size()
 var column=maxi(1,station_import_order_table.get_selected_column())
 for offset in range(1,rows.size()+1):
  var row=rows[posmod(index+direction*offset,rows.size())]
  if row.get_text(1)!=row.get_text(2):
   row.select(column)
   lookup_order_cell()
   return


func lookup_order_cell() -> void:
 var row=station_import_order_table.get_selected()
 var column=station_import_order_table.get_selected_column()
 if row==null or not row.visible or column<1:
  return
 var value=row.get_text(column)
 station_import_order_search.text=value
 find_station_import_order(value)
 row.select(column)
 station_import_order_table.scroll_to_item(row)


func jump_to_order_match(button: Button, column: int) -> void:
 if not button.visible:return
 var row=station_import_order_table.get_root().get_child(button.get_meta("row_index"))
 if not row.visible:
  station_import_order_changed_only.button_pressed=false
 row.select(column)
 station_import_order_table.scroll_to_item(row)


func clear_station_order_search() -> void:
 station_import_order_search_result.text=""
 order_jump_current.hide()
 order_jump_replacement.hide()
 station_import_order_table.deselect_all()
 var root=station_import_order_table.get_root()
 if root==null:return
 for row in root.get_children():
  row.clear_custom_bg_color(1)
  row.clear_custom_bg_color(2)


func find_station_import_order(value: String) -> void:
 clear_station_order_search()
 if not station_import_order_dialog.visible or not station_import_preview.has("current_order"):
  return
 var station=CrossDxf.parse_station(value)
 if not is_finite(station):
  station_import_order_search_result.text="STA를 미터 값 또는 km+m 형식으로 입력하세요."
  return
 var current_index=station_import_preview.current_order.find(station)
 if current_index<0:
  station_import_order_search_result.text="유지 STA 목록에 없습니다."
  return
 var replacement_index=station_import_preview.replacement_order.find(station)
 var rows=station_import_order_table.get_root().get_children()
 var highlight=Color(0.16,0.62,0.85,0.42)
 rows[current_index].set_custom_bg_color(1,highlight)
 rows[replacement_index].set_custom_bg_color(2,highlight)
 order_jump_current.set_meta("row_index",current_index)
 order_jump_replacement.set_meta("row_index",replacement_index)
 order_jump_current.show()
 order_jump_replacement.show()
 if rows[current_index].visible:
  station_import_order_table.scroll_to_item(rows[current_index])
 station_import_order_search_result.text="현재 %d번 → 교체 후 %d번" % [current_index+1,replacement_index+1]


func update_station_import_order_filter(changed_only: bool) -> void:
 var root=station_import_order_table.get_root()
 if root==null:
  return
 for row in root.get_children():
  row.visible=not changed_only or row.get_text(1)!=row.get_text(2)
 station_import_copy_order_button.text="표시된 행 복사" if changed_only else "비교표 복사"


func station_import_order_text() -> String:
 var root=station_import_order_table.get_root()
 if root==null:
  return ""
 var headings=PackedStringArray()
 for column in range(station_import_order_table.columns):
  headings.append(station_import_order_table.get_column_title(column))
 var lines=PackedStringArray(["\t".join(headings)])
 for row in root.get_children():
  if not row.visible:
   continue
  var cells=PackedStringArray()
  for column in range(station_import_order_table.columns):
   cells.append(row.get_text(column))
  lines.append("\t".join(cells))
 return "\n".join(lines)


func copy_station_import_order() -> void:
 if not station_import_order_dialog.visible:
  return
 var content=station_import_order_text()
 if content.is_empty():
  return
 DisplayServer.clipboard_set(content)
 station_import_copy_order_button.text="복사됨"


func copy_station_import_errors() -> void:
 if not station_import_error_dialog.visible or station_import_error_list.text.is_empty():
  return
 DisplayServer.clipboard_set(station_import_error_list.text)
 station_import_copy_errors_button.text="복사됨"


func copy_station_import_duplicates() -> void:
 if station_import_preview.is_empty() or station_import_preview.prepared.duplicates.is_empty():
  return
 DisplayServer.clipboard_set(station_import_duplicates_list.text)
 station_import_copy_duplicates_button.text="복사됨"


func update_station_import_list(new_only: bool) -> void:
 if station_import_preview.is_empty():return
 var stations=station_import_preview.new_stations if new_only else station_import_preview.final_stations
 station_import_list_title.text="신규 STA (m)" if new_only else "적용 후 담은 STA (m)"
 station_import_list.text=format_station_list(stations,"\n")
 station_import_list.set_caret_line(0)
 station_import_list.set_caret_column(0)
 station_import_list.scroll_vertical=0


func apply_station_import_preview() -> bool:
 var preview=station_import_preview
 station_import_preview={}
 if preview.is_empty() or preview.prepared.no_changes:return false
 if result_text().is_empty() or generation!=preview.generation or collected_stations!=preview.stations:
  status.text="산출 결과 또는 목록이 바뀌었습니다. 파일을 다시 선택하세요."
  return false
 var current_content=read_station_file(preview.path)
 if current_content==null:return false
 if current_content!=preview.content:
  if preview_station_import(preview.path,preview.prepared.replace_list):
   status.text="파일이 변경되었습니다. 새 미리보기를 확인한 뒤 적용하세요."
   station_import_dialog.dialog_text+="\n"+status.text
  return false
 return apply_station_import(preview.prepared)
