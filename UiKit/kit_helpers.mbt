/// - **Overlay**: builder-values — Pure-MoonBit headless accessible UI Kit parts (ARIA, state, keyboard, typeahead, virtual list) matching `opraying/effect-ui/UiKit` (`native + js`).

///|
/// Render a headless accessible button (`kit_button`).
pub fn[Props, Msg, R] kit_button(
  h : @Ui.ViewCtx[Props],
  on_press? : Msg,
  disabled~ : Bool = false,
  focusable_when_disabled~ : Bool = false,
  button_type~ : String = "button",
  element? : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let base = match element {
    Some(el) => el
    None => @UiHtml.html_button(h)
  }
  let b = base
    .attr("type", button_type)
    .attr("aria-disabled", if disabled { "true" } else { "false" })
    .bool_attr("disabled", disabled && !focusable_when_disabled)
  match (on_press, disabled) {
    (Some(msg), false) => b.on_click(msg)
    _ => b
  }
}

///|
/// Render a controlled headless input (`kit_input`).
pub fn[Props, Msg, R] kit_input(
  h : @Ui.ViewCtx[Props],
  value~ : String,
  on_update? : (String) -> Msg,
  disabled~ : Bool = false,
  element? : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let base = match element {
    Some(el) => el
    None => @UiHtml.html_input(h)
  }
  let b = base.prop_str("value", value).bool_attr("disabled", disabled)
  match (on_update, disabled) {
    (Some(cb), false) => b.on_input(cb)
    _ => b
  }
}

///|
/// Headless parts handle for `kit_checkbox`.
pub struct CheckboxParts[Msg, R] {
  priv checked : Bool
  priv disabled : Bool
  priv on_toggle : (Bool) -> Msg
  priv phantom : R?
}

///|
/// Decorate the checkbox root element with `role="checkbox"`, `aria-checked`, and toggle handler.
pub fn[Msg, R] CheckboxParts::root(
  self : CheckboxParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  let next = !self.checked
  let b = el
    .attr("type", "button")
    .attr("role", "checkbox")
    .attr("aria-checked", if self.checked { "true" } else { "false" })
    .attr("data-state", if self.checked { "checked" } else { "unchecked" })
    .bool_attr("disabled", self.disabled)
  if self.disabled {
    b
  } else {
    b.on_click((self.on_toggle)(next))
  }
}

///|
/// Decorate the checkbox visual indicator element.
pub fn[Msg, R] CheckboxParts::indicator(
  self : CheckboxParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el
  .attr("aria-hidden", "true")
  .attr("data-state", if self.checked { "checked" } else { "unchecked" })
}

///|
/// Render a headless accessible checkbox (`kit_checkbox`).
pub fn[Props, Msg, R] kit_checkbox(
  h : @Ui.ViewCtx[Props],
  checked~ : Bool,
  on_toggle~ : (Bool) -> Msg,
  disabled~ : Bool = false,
  view~ : (CheckboxParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  ignore(h)
  view({ checked, disabled, on_toggle, phantom: None, })
}

///|
/// Headless parts handle for `kit_switch`.
pub struct SwitchParts[Msg, R] {
  priv checked : Bool
  priv disabled : Bool
  priv on_toggle : (Bool) -> Msg
  priv phantom : R?
}

///|
/// Decorate the switch root element with `role="switch"` and `aria-checked`.
pub fn[Msg, R] SwitchParts::root(
  self : SwitchParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  let next = !self.checked
  let b = el
    .attr("type", "button")
    .attr("role", "switch")
    .attr("aria-checked", if self.checked { "true" } else { "false" })
    .attr("data-state", if self.checked { "checked" } else { "unchecked" })
    .bool_attr("disabled", self.disabled)
  if self.disabled {
    b
  } else {
    b.on_click((self.on_toggle)(next))
  }
}

///|
/// Decorate the switch thumb element.
pub fn[Msg, R] SwitchParts::thumb(
  self : SwitchParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el
  .attr("aria-hidden", "true")
  .attr("data-state", if self.checked { "checked" } else { "unchecked" })
}

///|
/// Render a headless accessible switch (`kit_switch`).
pub fn[Props, Msg, R] kit_switch(
  h : @Ui.ViewCtx[Props],
  checked~ : Bool,
  on_toggle~ : (Bool) -> Msg,
  disabled~ : Bool = false,
  view~ : (SwitchParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  ignore(h)
  view({ checked, disabled, on_toggle, phantom: None, })
}

///|
/// Headless parts handle for `kit_tabs`.
pub struct TabsParts[Msg, R] {
  priv active : String?
  priv disabled_map : Map[String, Bool]
  priv on_select : (String) -> Msg
  priv base_id : String
  priv phantom : R?
}

///|
/// Decorate the tabs root container.
pub fn[Msg, R] TabsParts::root(
  self : TabsParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  el.attr("data-tabs-root", self.base_id)
}

///|
/// Decorate the tab list element with `role="tablist"`.
pub fn[Msg, R] TabsParts::list(
  self : TabsParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  ignore(self)
  el.attr("role", "tablist")
}

///|
/// Decorate an individual tab button with `role="tab"`, `aria-selected`, and click handler.
pub fn[Msg, R] TabsParts::tab(
  self : TabsParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
  key : String,
) -> @Ui.ViewBuilder[Msg, R] {
  let selected = self.active == Some(key)
  let disabled = self.disabled_map.get(key).unwrap_or(false)
  let b = el
    .attr("type", "button")
    .attr("role", "tab")
    .id(self.base_id + "-tab-" + key)
    .attr("aria-selected", if selected { "true" } else { "false" })
    .attr("aria-controls", self.base_id + "-panel-" + key)
    .attr("tabindex", if selected { "0" } else { "-1" })
    .attr("data-state", if selected { "active" } else { "inactive" })
    .bool_attr("disabled", disabled)
  if disabled {
    b
  } else {
    b.on_click((self.on_select)(key))
  }
}

///|
/// Decorate a tab panel element with `role="tabpanel"` and `hidden` when inactive.
pub fn[Msg, R] TabsParts::panel(
  self : TabsParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
  key : String,
) -> @Ui.ViewBuilder[Msg, R] {
  let selected = self.active == Some(key)
  el
  .attr("role", "tabpanel")
  .id(self.base_id + "-panel-" + key)
  .attr("aria-labelledby", self.base_id + "-tab-" + key)
  .bool_attr("hidden", !selected)
}

///|
/// Render headless accessible tabs (`kit_tabs`).
pub fn[Props, Msg, R] kit_tabs(
  h : @Ui.ViewCtx[Props],
  value~ : String?,
  tabs~ : ArrayView[(String, Bool)],
  on_select~ : (String) -> Msg,
  view~ : (TabsParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let disabled_map : Map[String, Bool] = Map([])
  for pair in tabs {
    disabled_map[pair.0] = pair.1
  }
  view({
    active: value,
    disabled_map,
    on_select,
    base_id: h.id("tabs"),
    phantom: None,
  })
}

///|
/// Headless parts handle for `kit_dialog`.
pub struct DialogParts[Msg, R] {
  priv open : Bool
  priv modal : Bool
  priv on_open_change : (Bool) -> Msg
  priv base_id : String
  priv phantom : R?
}

///|
/// Decorate a trigger button that opens the dialog.
pub fn[Msg, R] DialogParts::trigger(
  self : DialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  el
  .attr("type", "button")
  .attr("aria-haspopup", "dialog")
  .attr("aria-expanded", if self.open { "true" } else { "false" })
  .on_click((self.on_open_change)(true))
}

///|
/// Conditionally decorate the `<dialog>` portal wrapper when `open == true`.
pub fn[Msg, R] DialogParts::portal(
  self : DialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  if !self.open {
    return None
  }
  Some(
    el
    .attr("popover", "manual")
    .bool_attr("open", true)
    .on_key_down(
      fn(k) {
        if k == "Escape" {
          Some((self.on_open_change)(false))
        } else {
          None
        }
      },
      prevent_default=true,
    ),
  )
}

///|
/// Decorate the dialog backdrop overlay element.
pub fn[Msg, R] DialogParts::backdrop(
  self : DialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el.attr("data-dialog-backdrop", "").on_click((self.on_open_change)(false))
}

///|
/// Decorate the dialog popup surface with `role="dialog"`, `aria-modal`, and label links.
pub fn[Msg, R] DialogParts::popup(
  self : DialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el
  .attr("role", "dialog")
  .attr("aria-modal", if self.modal { "true" } else { "false" })
  .attr("aria-labelledby", self.base_id + "-title")
  .attr("aria-describedby", self.base_id + "-desc")
}

///|
/// Decorate the dialog title heading with the linked `id`.
pub fn[Msg, R] DialogParts::title(
  self : DialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el.id(self.base_id + "-title")
}

///|
/// Decorate the dialog description paragraph with the linked `id`.
pub fn[Msg, R] DialogParts::description(
  self : DialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el.id(self.base_id + "-desc")
}

///|
/// Decorate a close button that requests closing the dialog.
pub fn[Msg, R] DialogParts::close(
  self : DialogParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el.attr("type", "button").on_click((self.on_open_change)(false))
}

///|
/// Render a headless accessible dialog (`kit_dialog`).
pub fn[Props, Msg, R] kit_dialog(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  on_open_change~ : (Bool) -> Msg,
  modal~ : Bool = true,
  view~ : (DialogParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  view({ open, modal, on_open_change, base_id: h.id("dialog"), phantom: None, })
}

///|
/// Headless parts handle for `kit_collapsible`.
pub struct CollapsibleParts[Msg, R] {
  priv open : Bool
  priv disabled : Bool
  priv on_open_change : (Bool) -> Msg
  priv base_id : String
  priv phantom : R?
}

///|
/// Decorate the collapsible root container.
pub fn[Msg, R] CollapsibleParts::root(
  self : CollapsibleParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  el.attr("data-state", if self.open { "open" } else { "closed" })
}

///|
/// Decorate the collapsible toggle button with `aria-expanded` and `aria-controls`.
pub fn[Msg, R] CollapsibleParts::trigger(
  self : CollapsibleParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let b = el
    .attr("type", "button")
    .attr("aria-expanded", if self.open { "true" } else { "false" })
    .attr("aria-controls", self.base_id + "-panel")
    .bool_attr("disabled", self.disabled)
  if self.disabled {
    b
  } else {
    b.on_click((self.on_open_change)(!self.open))
  }
}

///|
/// Decorate the collapsible content panel.
pub fn[Msg, R] CollapsibleParts::panel(
  self : CollapsibleParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  el.id(self.base_id + "-panel").bool_attr("hidden", !self.open)
}

///|
/// Render a headless collapsible region (`kit_collapsible`).
pub fn[Props, Msg, R] kit_collapsible(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  on_open_change~ : (Bool) -> Msg,
  disabled~ : Bool = false,
  view~ : (CollapsibleParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  view({
    open,
    disabled,
    on_open_change,
    base_id: h.id("collapsible"),
    phantom: None,
  })
}

///|
/// Headless parts handle for `kit_accordion`.
pub struct AccordionParts[Msg, R] {
  priv base_id : String
  priv phantom_m : Msg?
  priv phantom_r : R?
}

///|
/// Decorate the accordion root element.
pub fn[Msg, R] AccordionParts::root(
  self : AccordionParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom_m
  let _ = self.phantom_r
  el.attr("data-accordion", self.base_id)
}

///|
/// Render a headless accordion container (`kit_accordion`).
pub fn[Props, Msg, R] kit_accordion(
  h : @Ui.ViewCtx[Props],
  view~ : (AccordionParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  view({ base_id: h.id("accordion"), phantom_m: None, phantom_r: None, })
}

///|
/// Render an individual headless accordion item (`kit_accordion_item`).
pub fn[Props, Msg, R] kit_accordion_item(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  on_open_change~ : (Bool) -> Msg,
  disabled~ : Bool = false,
  view~ : (CollapsibleParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  kit_collapsible(h, open~, on_open_change~, disabled~, view~)
}

///|
/// Headless parts handle for `kit_radio_group`.
pub struct RadioGroupParts[Msg, R] {
  priv value : String?
  priv on_change : (String) -> Msg
  priv phantom : R?
}

///|
/// Decorate the radio group container with `role="radiogroup"`.
pub fn[Msg, R] RadioGroupParts::root(
  self : RadioGroupParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  el.attr("role", "radiogroup")
}

///|
/// Decorate a radio item with `role="radio"`, `aria-checked`, and selection click handler.
pub fn[Msg, R] RadioGroupParts::item(
  self : RadioGroupParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
  item_value : String,
  disabled~ : Bool = false,
) -> @Ui.ViewBuilder[Msg, R] {
  let checked = self.value == Some(item_value)
  let b = el
    .attr("type", "button")
    .attr("role", "radio")
    .attr("aria-checked", if checked { "true" } else { "false" })
    .attr("tabindex", if checked { "0" } else { "-1" })
    .bool_attr("disabled", disabled)
  if disabled {
    b
  } else {
    b.on_click((self.on_change)(item_value))
  }
}

///|
/// Render a headless accessible radio group (`kit_radio_group`).
pub fn[Props, Msg, R] kit_radio_group(
  h : @Ui.ViewCtx[Props],
  value~ : String?,
  on_change~ : (String) -> Msg,
  view~ : (RadioGroupParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  ignore(h)
  view({ value, on_change, phantom: None, })
}

///|
/// Headless parts handle for `kit_tooltip`.
pub struct TooltipParts[Msg, R] {
  priv open : Bool
  priv base_id : String
  priv on_open_change : (Bool) -> Msg
  priv phantom : R?
}

///|
/// Decorate the tooltip trigger element with hover/focus handlers and `aria-describedby`.
pub fn[Msg, R] TooltipParts::trigger(
  self : TooltipParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  let b = el
    .on("mouseenter", (self.on_open_change)(true))
    .on("mouseleave", (self.on_open_change)(false))
    .on("focus", (self.on_open_change)(true))
    .on("blur", (self.on_open_change)(false))
  if self.open {
    b.attr("aria-describedby", self.base_id + "-tip")
  } else {
    b
  }
}

///|
/// Decorate the tooltip popup element when open.
pub fn[Msg, R] TooltipParts::popup(
  self : TooltipParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  if !self.open {
    return None
  }
  Some(el.id(self.base_id + "-tip").attr("role", "tooltip"))
}

///|
/// Render a headless tooltip (`kit_tooltip`).
pub fn[Props, Msg, R] kit_tooltip(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  on_open_change~ : (Bool) -> Msg,
  view~ : (TooltipParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  view({ open, base_id: h.id("tooltip"), on_open_change, phantom: None, })
}

///|
/// Headless parts handle for `kit_popover`.
pub struct PopoverParts[Msg, R] {
  priv open : Bool
  priv on_open_change : (Bool) -> Msg
  priv base_id : String
  priv phantom : R?
}

///|
/// Decorate the popover trigger button.
pub fn[Msg, R] PopoverParts::trigger(
  self : PopoverParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  el
  .attr("type", "button")
  .attr("aria-expanded", if self.open { "true" } else { "false" })
  .attr("aria-controls", self.base_id + "-popup")
  .on_click((self.on_open_change)(!self.open))
}

///|
/// Conditionally decorate the popover popup when open.
pub fn[Msg, R] PopoverParts::popup(
  self : PopoverParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  if !self.open {
    return None
  }
  Some(
    el
    .id(self.base_id + "-popup")
    .attr("popover", "manual")
    .on_key_down(
      fn(k) {
        if k == "Escape" {
          Some((self.on_open_change)(false))
        } else {
          None
        }
      },
      prevent_default=true,
    ),
  )
}

///|
/// Render a headless popover (`kit_popover`).
pub fn[Props, Msg, R] kit_popover(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  on_open_change~ : (Bool) -> Msg,
  view~ : (PopoverParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  view({ open, on_open_change, base_id: h.id("popover"), phantom: None, })
}

///|
/// Headless parts handle for `kit_select`.
pub struct SelectParts[Msg, R] {
  priv open : Bool
  priv value : String?
  priv on_open_change : (Bool) -> Msg
  priv on_select : (String) -> Msg
  priv base_id : String
  priv phantom : R?
}

///|
/// Decorate the select trigger button (`role="combobox"`).
pub fn[Msg, R] SelectParts::trigger(
  self : SelectParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  el
  .attr("type", "button")
  .attr("role", "combobox")
  .attr("aria-expanded", if self.open { "true" } else { "false" })
  .attr("aria-controls", self.base_id + "-listbox")
  .on_click((self.on_open_change)(!self.open))
}

///|
/// Decorate the select popup listbox when open.
pub fn[Msg, R] SelectParts::listbox(
  self : SelectParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R]? {
  if !self.open {
    return None
  }
  Some(el.id(self.base_id + "-listbox").attr("role", "listbox"))
}

///|
/// Decorate a selectable option (`role="option"`, `aria-selected`).
pub fn[Msg, R] SelectParts::option(
  self : SelectParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
  option_value : String,
) -> @Ui.ViewBuilder[Msg, R] {
  let selected = self.value == Some(option_value)
  el
  .attr("role", "option")
  .attr("aria-selected", if selected { "true" } else { "false" })
  .on_click((self.on_select)(option_value))
}

///|
/// Render a headless select widget (`kit_select`).
pub fn[Props, Msg, R] kit_select(
  h : @Ui.ViewCtx[Props],
  open~ : Bool,
  value~ : String?,
  on_open_change~ : (Bool) -> Msg,
  on_select~ : (String) -> Msg,
  view~ : (SelectParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  view({
    open,
    value,
    on_open_change,
    on_select,
    base_id: h.id("select"),
    phantom: None,
  })
}

///|
/// Headless parts handle for `kit_progress`.
pub struct ProgressParts[Msg, R] {
  priv value : Double?
  priv min : Double
  priv max : Double
  priv phantom_m : Msg?
  priv phantom_r : R?
}

///|
/// Decorate the progress bar root with `role="progressbar"` and `aria-value*`.
pub fn[Msg, R] ProgressParts::root(
  self : ProgressParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom_m
  let _ = self.phantom_r
  let b = el
    .attr("role", "progressbar")
    .attr("aria-valuemin", self.min.to_string())
    .attr("aria-valuemax", self.max.to_string())
  match self.value {
    Some(v) => b.attr("aria-valuenow", v.to_string())
    None => b.attr("data-indeterminate", "true")
  }
}

///|
/// Render a headless accessible progress bar (`kit_progress`).
pub fn[Props, Msg, R] kit_progress(
  h : @Ui.ViewCtx[Props],
  value~ : Double?,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  view~ : (ProgressParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  ignore(h)
  view({ value, min, max, phantom_m: None, phantom_r: None, })
}

///|
/// Headless parts handle for `kit_slider`.
pub struct SliderParts[Msg, R] {
  priv value : Double
  priv min : Double
  priv max : Double
  priv step : Double
  priv on_change : (Double) -> Msg
  priv phantom : R?
}

///|
/// Decorate the slider thumb with `role="slider"`, `aria-value*`, and arrow-key stepping.
pub fn[Msg, R] SliderParts::thumb(
  self : SliderParts[Msg, R],
  el : @Ui.ViewBuilder[Msg, R],
) -> @Ui.ViewBuilder[Msg, R] {
  let _ = self.phantom
  el
  .attr("role", "slider")
  .attr("tabindex", "0")
  .attr("aria-valuemin", self.min.to_string())
  .attr("aria-valuemax", self.max.to_string())
  .attr("aria-valuenow", self.value.to_string())
  .on_key_down(
    fn(k) {
      match k {
        "ArrowRight" | "ArrowUp" => {
          let next = self.value + self.step
          Some((self.on_change)(if next > self.max { self.max } else { next }))
        }
        "ArrowLeft" | "ArrowDown" => {
          let next = self.value - self.step
          Some((self.on_change)(if next < self.min { self.min } else { next }))
        }
        "Home" => Some((self.on_change)(self.min))
        "End" => Some((self.on_change)(self.max))
        _ => None
      }
    },
    prevent_default=true,
  )
}

///|
/// Render a headless accessible slider (`kit_slider`).
pub fn[Props, Msg, R] kit_slider(
  h : @Ui.ViewCtx[Props],
  value~ : Double,
  on_change~ : (Double) -> Msg,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  step~ : Double = 1.0,
  view~ : (SliderParts[Msg, R]) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  ignore(h)
  view({ value, min, max, step, on_change, phantom: None, })
}

///|
/// Keyboard typeahead buffer stored in a component `Model`.
#derive(Eq, Debug)
pub struct TypeaheadState {
  typed : String
  typed_from : Int32
  matched : Int32
}

///|
/// Create an empty `TypeaheadState`.
pub fn TypeaheadState::initial() -> TypeaheadState {
  { typed: "", typed_from: -1, matched: -1, }
}

///|
/// Return whether the user is actively typing a prefix.
pub fn TypeaheadState::is_typing(self : TypeaheadState) -> Bool {
  self.typed != ""
}

///|
/// Clear the typed buffer while keeping the last matched index.
pub fn TypeaheadState::reset(self : TypeaheadState) -> TypeaheadState {
  { ..self, typed: "", }
}

///|
/// Advance typeahead search across `labels` starting from `current_index`.
pub fn TypeaheadState::advance(
  self : TypeaheadState,
  ch : String,
  labels : ArrayView[String],
  current_index~ : Int32 = -1,
) -> TypeaheadState {
  let query = (self.typed + ch).to_lower()
  let n = labels.length()
  if n == 0 {
    return { typed: query, typed_from: current_index, matched: -1, }
  }
  let start = if self.typed == "" {
    if current_index >= 0 {
      (current_index + 1) % n
    } else {
      0
    }
  } else if self.typed_from >= 0 {
    self.typed_from
  } else {
    0
  }
  for offset in 0..<n {
    let idx = (start + offset) % n
    if labels[idx].to_lower().has_prefix(query) {
      return { typed: query, typed_from: start, matched: idx, }
    }
  }
  { typed: query, typed_from: start, matched: -1, }
}

///|
/// Visible window bounds `(start_index, end_index_exclusive, top_offset_px, total_height_px)` for virtualized lists.
#derive(Eq, Debug)
pub(all) struct VirtualWindow {
  start : Int32
  end : Int32
  offset_top : Double
  total_height : Double
}

///|
/// Compute the visible item range for a fixed-height virtual list.
pub fn virtual_list_window(
  count~ : Int32,
  item_height~ : Double,
  scroll_top~ : Double,
  viewport_height~ : Double,
  overscan~ : Int32 = 2,
) -> VirtualWindow {
  if count <= 0 || item_height <= 0.0 {
    return { start: 0, end: 0, offset_top: 0.0, total_height: 0.0, }
  }
  let raw_start = (scroll_top / item_height).to_int() - overscan
  let start = if raw_start < 0 {
    0
  } else if raw_start > count {
    count
  } else {
    raw_start
  }
  let visible = (viewport_height / item_height).ceil().to_int() +
    overscan * 2 +
    1
  let raw_end = start + visible
  let end = if raw_end > count { count } else { raw_end }
  {
    start,
    end,
    offset_top: start.to_double() * item_height,
    total_height: count.to_double() * item_height,
  }
}
