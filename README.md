# Ubuntu 22.04 with ROS 2 Humble & ROS Noetic

Docker image with ROS 2 Humble, ROS Noetic and `ros1_bridge` on Ubuntu 22.04,
meant to be used through [Distrobox](https://distrobox.it).

- **ROS 2 Humble**: from the official `osrf/ros:humble-desktop-full` image
- **ROS Noetic**: `desktop-full` from the community PPA
  [`ros-for-jammy/noetic`](https://launchpad.net/~ros-for-jammy/+archive/ubuntu/noetic)
- **Built from source**: `ros1_bridge`, plus Noetic packages missing from the PPA
  (`ros_controllers`, `velodyne`, `can_msgs`, `urdf_geometry_parser`,
  `four_wheel_steering_msgs`)

Only `amd64` is supported. ROS Noetic is end-of-life and is not officially
supported on Ubuntu 22.04.

## Setup

Requires Docker and Distrobox.

```bash
git clone https://github.com/manoedinata/ubuntu22-ros-humble-noetic-docker.git
cd ubuntu22-ros-humble-noetic-docker
docker build -t ubuntu22-ros-humble-noetic .
distrobox assemble create
```

This creates a box named `ros` from `distrobox.ini`. Remove `nvidia=true` from
that file if you do not have an NVIDIA GPU.

Compiling `ros1_bridge` needs roughly 1 GB of RAM per job. The default is 4 jobs;
use `--build-arg JOBS=2` if memory is limited.

## Usage

Open each terminal with `distrobox enter ros`, then source only what that
terminal needs.

```bash
# Terminal 1: ROS Noetic master
source /opt/ros/noetic/setup.bash
roscore
```

```bash
# Terminal 2: bridge (source Noetic first, then Humble)
source /opt/ros/noetic/setup.bash
source /opt/ros/humble/setup.bash
ros2 run ros1_bridge dynamic_bridge
```

```bash
# Terminal 3: ROS Noetic talker
source /opt/ros/noetic/setup.bash
rosrun rospy_tutorials talker
```

```bash
# Terminal 4: ROS 2 Humble listener
source /opt/ros/humble/setup.bash
ros2 topic echo /chatter std_msgs/msg/String
```

The `ROS_DISTRO was set to ... before` warning is expected.

The bridge only supports message types that existed in both distros when it was
built. To bridge other types, rebuild `ros1_bridge` with both versions of the
message package sourced.

## Test

Checks that messages cross the bridge in both directions:

```bash
distrobox enter ros -- ./test.sh
```
