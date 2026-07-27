══╡ EXCEPTION CAUGHT BY RENDERING LIBRARY
╞═════════════════════════════════════════════════════════
The following assertion was thrown during performLayout():
BoxConstraints forces an infinite width.
These invalid constraints were provided to RenderPhysicalShape's layout()
function by the following
function, which probably computed the invalid constraints in question:
  RenderConstrainedBox.performLayout
  (package:flutter/src/rendering/proxy_box.dart:293:14)
The offending constraints were:
  BoxConstraints(w=Infinity, h=48.0)

The relevant error-causing widget was:
  ElevatedButton
  ElevatedButton:file:///Users/apple/Documents/nelo/lib/widgets/custom_button.da
  rt:29:14

When the exception was thrown, this was the stack:
#0      BoxConstraints.debugAssertIsValid.<anonymous closure>.throwError
(package:flutter/src/rendering/box.dart:549:9)
#1      BoxConstraints.debugAssertIsValid.<anonymous closure>
(package:flutter/src/rendering/box.dart:611:11)
#2      BoxConstraints.debugAssertIsValid
(package:flutter/src/rendering/box.dart:619:6)
#3      RenderObject.layout (package:flutter/src/rendering/object.dart:2675:19)
#4      RenderConstrainedBox.performLayout
(package:flutter/src/rendering/proxy_box.dart:293:14)
#5      RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#6      ChildLayoutHelper.layoutChild
(package:flutter/src/rendering/layout_helper.dart:62:11)
#7      _RenderInputPadding._computeSize
(package:flutter/src/material/button_style_button.dart:698:41)
#8      _RenderInputPadding.performLayout
(package:flutter/src/material/button_style_button.dart:728:12)
#9      RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#10     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#11     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#12     RenderConstrainedBox.performLayout
(package:flutter/src/rendering/proxy_box.dart:293:14)
#13     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#14     ChildLayoutHelper.layoutChild
(package:flutter/src/rendering/layout_helper.dart:62:11)
#15     RenderFlex._computeSizes
(package:flutter/src/rendering/flex.dart:1161:28)
#16     RenderFlex.performLayout
(package:flutter/src/rendering/flex.dart:1257:32)
#17     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#18     ChildLayoutHelper.layoutChild
(package:flutter/src/rendering/layout_helper.dart:62:11)
#19     RenderFlex._computeSizes
(package:flutter/src/rendering/flex.dart:1161:28)
#20     RenderFlex.performLayout
(package:flutter/src/rendering/flex.dart:1257:32)
#21     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#22     RenderPadding.performLayout
(package:flutter/src/rendering/shifted_box.dart:243:12)
#23     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#24     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#25     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#26     RenderConstrainedBox.performLayout
(package:flutter/src/rendering/proxy_box.dart:293:14)
#27     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#28     ChildLayoutHelper.layoutChild
(package:flutter/src/rendering/layout_helper.dart:62:11)
#29     RenderFlex._computeSizes
(package:flutter/src/rendering/flex.dart:1161:28)
#30     RenderFlex.performLayout
(package:flutter/src/rendering/flex.dart:1257:32)
#31     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#32     RenderPadding.performLayout
(package:flutter/src/rendering/shifted_box.dart:243:12)
#33     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#34     _RenderSingleChildViewport.performLayout
(package:flutter/src/widgets/single_child_scroll_view.dart:502:14)
#35     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#36     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#37     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#38     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#39     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#40     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#41     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#42     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#43     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#44     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#45     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#46     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#47     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#48     RenderPadding.performLayout
(package:flutter/src/rendering/shifted_box.dart:243:12)
#49     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#50     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#51     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#52     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#53     _RenderCustomClip.performLayout
(package:flutter/src/rendering/proxy_box.dart:1481:11)
#54     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#55     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#56     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#57     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#58     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#59     ChildLayoutHelper.layoutChild
(package:flutter/src/rendering/layout_helper.dart:62:11)
#60     RenderStack._computeSize
(package:flutter/src/rendering/stack.dart:645:43)
#61     RenderStack.performLayout
(package:flutter/src/rendering/stack.dart:680:12)
#62     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#63     MultiChildLayoutDelegate.layoutChild
(package:flutter/src/rendering/custom_layout.dart:180:12)
#64     _ScaffoldLayout.performLayout
(package:flutter/src/material/scaffold.dart:1112:7)
#65     MultiChildLayoutDelegate._callPerformLayout
(package:flutter/src/rendering/custom_layout.dart:249:7)
#66     RenderCustomMultiChildLayoutBox.performLayout
(package:flutter/src/rendering/custom_layout.dart:420:14)
#67     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#68     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#69     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#70     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#71     _RenderCustomClip.performLayout
(package:flutter/src/rendering/proxy_box.dart:1481:11)
#72     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#73     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#74     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#75     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#76     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#77     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#78     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#79     ChildLayoutHelper.layoutChild
(package:flutter/src/rendering/layout_helper.dart:62:11)
#80     RenderStack._computeSize
(package:flutter/src/rendering/stack.dart:645:43)
#81     RenderStack.performLayout
(package:flutter/src/rendering/stack.dart:680:12)
#82     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#83     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#84     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#85     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#86     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#87     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#88     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#89     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#90     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#91     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#92     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#93     RenderOffstage.performLayout
(package:flutter/src/rendering/proxy_box.dart:3846:14)
#94     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#95     RenderProxyBoxMixin.performLayout
(package:flutter/src/rendering/proxy_box.dart:115:18)
#96     RenderObject.layout (package:flutter/src/rendering/object.dart:2775:7)
#97     _RenderTheaterMixin.layoutChild
(package:flutter/src/widgets/overlay.dart:1084:13)
#98     _RenderTheater.performLayout
(package:flutter/src/widgets/overlay.dart:1429:9)
#99     RenderObject._layoutWithoutResize
(package:flutter/src/rendering/object.dart:2623:7)
#100    PipelineOwner.flushLayout
(package:flutter/src/rendering/object.dart:1170:18)
#101    PipelineOwner.flushLayout
(package:flutter/src/rendering/object.dart:1183:15)
#102    RendererBinding.drawFrame
(package:flutter/src/rendering/binding.dart:629:23)
#103    WidgetsBinding.drawFrame
(package:flutter/src/widgets/binding.dart:1264:13)
#104    RendererBinding._handlePersistentFrameCallback
(package:flutter/src/rendering/binding.dart:495:5)
#105    SchedulerBinding._invokeFrameCallback
(package:flutter/src/scheduler/binding.dart:1434:15)
#106    SchedulerBinding.handleDrawFrame
(package:flutter/src/scheduler/binding.dart:1347:9)
#107    SchedulerBinding._handleDrawFrame
(package:flutter/src/scheduler/binding.dart:1200:5)
#108    _invoke (dart:ui/hooks.dart:356:13)
#109    PlatformDispatcher._drawFrame (dart:ui/platform_dispatcher.dart:444:5)
#110    _drawFrame (dart:ui/hooks.dart:328:31)

The following RenderObject was being processed when the exception was fired:
RenderConstrainedBox#73ddc relayoutBoundary=up24 NEEDS-LAYOUT NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE:
  creator: ConstrainedBox ← _InputPadding ← Semantics ← ElevatedButton ←
  SizedBox ← CustomButton ←
    PrimaryButton ← Row ← Column ← Padding ← DecoratedBox ← ConstrainedBox ← ⋯
  parentData: offset=Offset(0.0, 0.0) (can use size)
  constraints: BoxConstraints(0.0<=w<=Infinity, h=48.0)
  size: MISSING
  additionalConstraints: BoxConstraints(w=Infinity, 48.0<=h<=Infinity)
This RenderObject had the following descendants (showing up to depth 5):
    child: RenderPhysicalShape#1f1e6 NEEDS-LAYOUT NEEDS-PAINT
    NEEDS-COMPOSITING-BITS-UPDATE
      child: RenderCustomPaint#1369f NEEDS-LAYOUT NEEDS-PAINT
      NEEDS-COMPOSITING-BITS-UPDATE
        child: _RenderInkFeatures#083ec NEEDS-LAYOUT NEEDS-PAINT
        NEEDS-COMPOSITING-BITS-UPDATE
          child: RenderSemanticsAnnotations#c8b1f NEEDS-LAYOUT NEEDS-PAINT
          NEEDS-COMPOSITING-BITS-UPDATE
            child: RenderMouseRegion#b3ebc NEEDS-LAYOUT NEEDS-PAINT
            NEEDS-COMPOSITING-BITS-UPDATE
════════════════════════════════════════════════════════════════════════════════
════════════════════

Another exception was thrown: RenderBox was not laid out:
RenderConstrainedBox#73ddc relayoutBoundary=up24 NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out:
_RenderInputPadding#2544e relayoutBoundary=up23 NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out:
RenderSemanticsAnnotations#57919 relayoutBoundary=up22 NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out:
RenderConstrainedBox#82215 relayoutBoundary=up21 NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out: RenderFlex#49ca8
relayoutBoundary=up20 NEEDS-PAINT NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out: RenderFlex#e42f3
relayoutBoundary=up19 NEEDS-PAINT NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out: RenderPadding#cf810
relayoutBoundary=up18 NEEDS-PAINT NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out:
RenderDecoratedBox#f64fd relayoutBoundary=up17 NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out:
RenderConstrainedBox#4347c relayoutBoundary=up16 NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out: RenderFlex#9847e
relayoutBoundary=up15 NEEDS-PAINT NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out: RenderPadding#1a938
relayoutBoundary=up14 NEEDS-PAINT NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out:
_RenderSingleChildViewport#9568a relayoutBoundary=up13 NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out:
RenderIgnorePointer#eb2e2 relayoutBoundary=up12 NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out:
RenderSemanticsAnnotations#d127d relayoutBoundary=up11 NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out:
RenderPointerListener#c032b relayoutBoundary=up10 NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out:
RenderSemanticsGestureHandler#b5db9 relayoutBoundary=up9 NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out:
RenderPointerListener#01d7d relayoutBoundary=up8 NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out:
_RenderScrollSemantics#28ad8 relayoutBoundary=up7 NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out: RenderPadding#fdd4b
relayoutBoundary=up6 NEEDS-PAINT NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out:
_RenderInkFeatures#92d29 relayoutBoundary=up5 NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out:
RenderPhysicalModel#a6f12 relayoutBoundary=up4 NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out:
RenderIgnorePointer#9826b relayoutBoundary=up3 NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out:
_RenderVisibility#7ca97 relayoutBoundary=up2 NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out:
RenderIndexedStack#03073 relayoutBoundary=up1 NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out:
RenderConstrainedBox#4347c relayoutBoundary=up16 NEEDS-PAINT
Another exception was thrown: RenderBox was not laid out: RenderFlex#9847e
relayoutBoundary=up15 NEEDS-PAINT NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out: RenderPadding#1a938
relayoutBoundary=up14 NEEDS-PAINT NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: RenderBox was not laid out:
_RenderSingleChildViewport#9568a relayoutBoundary=up13 NEEDS-PAINT
Another exception was thrown: RenderBox was not laid out:
RenderIgnorePointer#eb2e2 relayoutBoundary=up12 NEEDS-PAINT
Another exception was thrown: RenderBox was not laid out:
RenderSemanticsAnnotations#d127d relayoutBoundary=up11 NEEDS-PAINT
Another exception was thrown: RenderBox was not laid out:
RenderPointerListener#c032b relayoutBoundary=up10 NEEDS-PAINT
Another exception was thrown: RenderBox was not laid out:
RenderSemanticsGestureHandler#b5db9 relayoutBoundary=up9 NEEDS-PAINT
Another exception was thrown: RenderBox was not laid out:
RenderPointerListener#01d7d relayoutBoundary=up8 NEEDS-PAINT
Another exception was thrown: RenderBox was not laid out:
_RenderScrollSemantics#28ad8 relayoutBoundary=up7 NEEDS-PAINT
Another exception was thrown: RenderBox was not laid out: RenderPadding#fdd4b
relayoutBoundary=up6 NEEDS-PAINT
Another exception was thrown: RenderBox was not laid out:
_RenderInkFeatures#92d29 relayoutBoundary=up5 NEEDS-PAINT
Another exception was thrown: RenderBox was not laid out:
RenderPhysicalModel#a6f12 relayoutBoundary=up4 NEEDS-PAINT
Another exception was thrown: RenderBox was not laid out:
RenderIgnorePointer#9826b relayoutBoundary=up3 NEEDS-PAINT
Another exception was thrown: RenderBox was not laid out:
_RenderVisibility#7ca97 relayoutBoundary=up2 NEEDS-PAINT
Another exception was thrown: RenderBox was not laid out:
RenderIndexedStack#03073 relayoutBoundary=up1 NEEDS-PAINT
NEEDS-COMPOSITING-BITS-UPDATE
Another exception was thrown: 'package:flutter/src/rendering/proxy_box.dart':
Failed assertion: line 2116 pos 12: 'hasSize': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5696 pos 14: '!childSemantics.renderObject._needsLayout':
is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.
Another exception was thrown: 'package:flutter/src/rendering/object.dart':
Failed assertion: line 5466 pos 14: '!semantics.parentDataDirty': is not true.