#include <stdio.h>
#include <string>
#include <vector>

int main()
{
	std::vector<std::string> names;
	names.push_back("sonic3-fnf-port");
	names.push_back("ps4");
	for (size_t i = 0; i < names.size(); i++)
		printf("%s\n", names[i].c_str());
	return 0;
}
