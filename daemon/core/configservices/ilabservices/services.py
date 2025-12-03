import abc
from typing import Any

from core.config import Configuration
from core.configservice.base import ConfigService, ConfigServiceMode
from core.emane.nodes import EmaneNet
from core.nodes.base import CoreNodeBase, NodeBase
from core.nodes.interface import DEFAULT_MTU, CoreInterface
from core.nodes.network import PtpNet, WlanNode
from core.nodes.physical import Rj45Node
from core.nodes.wireless import WirelessNode

GROUP: str = "ilab"

class IlabService(ConfigService):
    name: str = "IlabService"
    group: str = GROUP
    directories: list[str] = []
    files: list[str] = ["runsetup.sh"]
    executables: list[str] = ["touch", "echo"]
    dependencies: list[str] = []
    startup: list[str] = ["bash runsetup.sh"]
    validate: list[str] = []
    shutdown: list[str] = []
    validation_mode: ConfigServiceMode = ConfigServiceMode.BLOCKING
    default_configs: list[Configuration] = []
    modes: dict[str, dict[str, str]] = {}
