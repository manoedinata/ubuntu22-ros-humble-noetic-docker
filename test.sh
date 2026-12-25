#!/bin/bash
# Run inside the box: checks ros1_bridge passes std_msgs/String both ways.
export ROS_MASTER_URI=http://localhost:11411 ROS_DOMAIN_ID=77
r1() { bash -c 'source /opt/ros/noetic/setup.bash; exec "$@"' _ "$@"; }
r2() { bash -c 'source /opt/ros/humble/setup.bash; exec "$@"' _ "$@"; }
both() { bash -c 'source /opt/ros/noetic/setup.bash; source /opt/ros/humble/setup.bash; exec "$@"' _ "$@"; }

trap 'kill $(jobs -p) 2>/dev/null; wait 2>/dev/null' EXIT
r1 roscore -p 11411 >/dev/null 2>&1 &
sleep 4
both ros2 run ros1_bridge dynamic_bridge >/dev/null 2>&1 &
r1 rostopic pub -r 5 /from1 std_msgs/String 'data: hello1' >/dev/null 2>&1 &
r2 ros2 topic pub -r 5 /from2 std_msgs/msg/String 'data: hello2' >/dev/null 2>&1 &

fail=0
r2 timeout 20 ros2 topic echo --once /from1 std_msgs/msg/String | grep -q hello1 \
    && echo "OK   noetic -> humble" || { echo "FAIL noetic -> humble"; fail=1; }
r1 timeout 20 rosrun rospy_tutorials listener chatter:=/from2 2>&1 | grep -qm1 hello2 \
    && echo "OK   humble -> noetic" || { echo "FAIL humble -> noetic"; fail=1; }
exit $fail
